-- Shared portal simulation. All numerical balance is provisional.
local P=require("src.progression")
local C=require("src.combat")
local E=require("src.equipment")
local Life=require("src.lifecycle")
local Rep=require("src.reputation")
local M={}
local ranks={"E","D","C","B","A","S"}
local power={14,25,42,65,95,140}
local biomes={
    {name="Caverna cristalina",monster="Aranha de cristal",boss="Guardiao mineral",loot="Cristal"},
    {name="Floresta obscura",monster="Lobo espectral",boss="Fera ancestral",loot="Essencia"},
    {name="Ruinas subterraneas",monster="Sentinela",boss="Colosso",loot="Fragmento"},
    {name="Pantano arcano",monster="Serpente de mana",boss="Hidra",loot="Nucleo"}
}
local function rankIndex(rank)
    for i,r in ipairs(ranks) do if rank==r then return i end end
    return 0
end
function M.new(rng)
    return {month=0,nextId=1,open={},history={},ruptures=0,cleared=0},rng or math.random
end
function M.spawn(w,rng,tier)
    rng=rng or math.random
    if not tier then
        local n=rng(1,100)
        tier=n<=40 and 1 or n<=65 and 2 or n<=82 and 3 or n<=92 and 4 or n<=98 and 5 or 6
    end
    assert(ranks[tier],"Invalid portal tier")
    local b=biomes[rng(1,#biomes)]
    local count=rng(2,5)+tier
    local d={id=w.nextId,rank=ranks[tier],tier=tier,biome=b.name,monster=b.monster,
        boss=b.boss,loot=b.loot,count=count,difficulty=power[tier]+count,
        expires=w.month+rng(2,4),reward=80*tier+count*15,xp=35*tier+count*5}
    if w.cityIds and #w.cityIds>0 then d.cityId=w.cityIds[rng(1,#w.cityIds)] end
    w.nextId=w.nextId+1
    w.open[#w.open+1]=d
    return d
end
local function close(w,index,status,name)
    local d=table.remove(w.open,index)
    d.status,d.closedMonth,d.closedBy=status,w.month,name
    w.history[#w.history+1]=d
    if #w.history>100 then table.remove(w.history,1) end
    if status=="rupture" then w.ruptures=w.ruptures+1 else w.cleared=w.cleared+1 end
end
function M.find(w,id)
    for i,d in ipairs(w.open) do if d.id==id then return d,i end end
end
function M.allowed(p,d)
    if not d then return false,"Portal indisponivel." end
    if p.dead or p.fatalCause then return false,"Personagem indisponivel." end
    if p.age and p.age<18 then return false,"Expedicoes apenas para adultos." end
    if not p.awakened then return false,"Apenas despertados podem entrar." end
    if d.cityId and p.cityId~=d.cityId then return false,"Portal em outra cidade." end
    if rankIndex(p.rank)<d.tier then return false,"Rank oficial insuficiente." end
    if (p.recovery or 0)>0 then return false,"Recupere-se antes de outra expedicao." end
    return true
end
function M.chance(p,d)
    local skill=p.activeAbility and p.abilities[p.activeAbility]
    local gear=E.bonuses(p)
    local strength=p.strength+p.mana+p.endurance+2*(skill and skill.level or 0)+gear.attack+gear.defense
    return math.max(5,math.min(95,math.floor(50+3*(strength-d.difficulty))))
end
function M.start(w,p,id,allies)
    local d=M.find(w,id)
    local ok,reason=M.allowed(p,d)
    if not ok then return nil,reason end
    local seen={[p]=true}
    for i,ally in ipairs(allies or {}) do
        if i>2 or seen[ally] or not p.guildId or ally.guildId~=p.guildId or not M.allowed(ally,d) then return nil,"Equipe invalida." end
        seen[ally]=true
    end
    return C.start(p,d,allies)
end
function M.finish(w,b,rng)
    if b.finalized or b.status=="active" then return false,"Combate ainda ativo ou ja encerrado." end
    local d,i=M.find(w,b.portalId)
    if not d then return false,"Portal indisponivel." end
    b.finalized=true
    local p=b.person
    C.practice(b)
    rng=rng or math.random
    local function wounded(person)
        person.recovery=2
        if w.mortality and rng(1,100)<=Life.combatRisk(d.tier) then person.fatalCause="Ferimentos em expedicao" end
    end
    for _,ally in ipairs(b.team) do if ally.hp==0 then wounded(ally.person) end end
    if b.status=="won" then
        local people={p}
        for _,ally in ipairs(b.team) do people[#people+1]=ally.person end
        local function share(total,index)
            return math.floor(total/#people)+(index<=total%#people and 1 or 0)
        end
        for index,member in ipairs(people) do
            member.money=member.money+share(d.reward,index)
            member.inventory=member.inventory or {}
            member.inventory[d.loot]=(member.inventory[d.loot] or 0)+share(d.count,index)
            P.gain(member,math.floor(share(d.xp,index)*(member.talentFactor or 1)))
        end
        Rep.portal(w,d,people)
        d.participantIds={}
        for _,member in ipairs(people) do if member.socialId then d.participantIds[#d.participantIds+1]=member.socialId end end
        close(w,i,"cleared",p.name)
        return true,string.format("Portal #%d concluido: sua parte +%d creditos, %d %s.",d.id,share(d.reward,1),share(d.count,1),d.loot)
    end
    if b.status=="lost" then
        wounded(p)
        if p.fatalCause then return true,"Ferimentos fatais. Portal permanece aberto." end
        return true,"Derrota. Portal aberto; 1 mes de recuperacao apos esta acao."
    end
    return true,"Expedicao abandonada. Portal continua aberto."
end
function M.raid(w,p,id,rng,allies)
    local b,reason=M.start(w,p,id,allies)
    if not b then return false,reason end
    C.auto(b,rng)
    return M.finish(w,b,rng)
end
function M.choose(w,p)
    local best
    for _,d in ipairs(w.open) do
        if M.allowed(p,d) and M.chance(p,d)>=55 and (not best or d.reward>best.reward) then best=d end
    end
    return best
end
function M.tick(w,rng)
    rng=rng or math.random
    w.month=w.month+1
    for i=#w.open,1,-1 do
        if w.open[i].expires<=w.month then close(w,i,"rupture",nil) end
    end
    if #w.open<6 then M.spawn(w,rng) end
end
return M
