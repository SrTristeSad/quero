-- Shared portal simulation. All numerical balance is provisional.
local P=require("src.progression")
local C=require("src.combat")
local E=require("src.equipment")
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
    if not p.awakened then return false,"Apenas despertados podem entrar." end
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
function M.start(w,p,id)
    local d=M.find(w,id)
    local ok,reason=M.allowed(p,d)
    if not ok then return nil,reason end
    return C.start(p,d)
end
function M.finish(w,b)
    if b.finalized or b.status=="active" then return false,"Combate ainda ativo ou ja encerrado." end
    local d,i=M.find(w,b.portalId)
    if not d then return false,"Portal indisponivel." end
    b.finalized=true
    local p=b.person
    C.practice(b)
    if b.status=="won" then
        p.money=p.money+d.reward
        p.inventory=p.inventory or {}
        p.inventory[d.loot]=(p.inventory[d.loot] or 0)+d.count
        P.gain(p,math.floor(d.xp*(p.talentFactor or 1)))
        close(w,i,"cleared",p.name)
        return true,string.format("Portal #%d concluido: +%d creditos, %d %s.",d.id,d.reward,d.count,d.loot)
    end
    if b.status=="lost" then
        p.recovery=2
        return true,"Derrota. Portal aberto; 1 mes de recuperacao apos esta acao."
    end
    return true,"Expedicao abandonada. Portal continua aberto."
end
function M.raid(w,p,id,rng)
    local b,reason=M.start(w,p,id)
    if not b then return false,reason end
    C.auto(b,rng)
    return M.finish(w,b)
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
