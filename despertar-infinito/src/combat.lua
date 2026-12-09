-- Pure turn-based combat shared by player and NPCs.
local A=require("src.awakening")
local E=require("src.equipment")
local M={}
local effects={
    ["Barreira"]="guard",["Reforco"]="guard",
    ["Corte de energia"]="attack",["Passo veloz"]="attack",
    ["Pulso arcano"]="attack",["Escudo arcano"]="guard",
    ["Restauracao"]="heal",["Purificacao"]="heal",
    ["Encantamento"]="attack",["Reparo"]="heal",
    ["Deteccao"]="focus",["Extracao"]="focus"
}
function M.start(p,d,allies)
    local gear=E.bonuses(p)
    local maxHp=55+p.endurance*7+gear.hp
    local maxMana=12+p.mana*3+gear.mana
    local enemies={}
    for i=1,d.count+1 do
        local boss=i==d.count+1
        local hp=math.floor((12+d.difficulty*0.7)*(boss and 1.7 or 1))
        enemies[i]={name=boss and d.boss or d.monster,hp=hp,maxHp=hp,
            attack=math.max(2,math.floor(d.difficulty*(boss and 0.37 or 0.22))),
            boss=boss}
    end
    local team={}
    for _,ally in ipairs(allies or {}) do
        local bonus=E.bonuses(ally)
        local hp=55+ally.endurance*7+bonus.hp
        local mana=12+ally.mana*3+bonus.mana
        team[#team+1]={person=ally,gear=bonus,hp=hp,maxHp=hp,mana=mana,maxMana=mana,uses={}}
    end
    return {person=p,team=team,gear=gear,portalId=d.id,enemies=enemies,index=1,hp=maxHp,maxHp=maxHp,
        mana=maxMana,maxMana=maxMana,turn=0,status="active",log="A expedicao comecou.",uses={}}
end
function M.effect(p)
    return effects[p.activeAbility]
end
function M.step(b,action,rng)
    if b.status~="active" then return false,"Combate encerrado." end
    rng=rng or math.random
    local p,e=b.person,b.enemies[b.index]
    local skill=p.activeAbility and p.abilities[p.activeAbility]
    local effect=M.effect(p)
    local cost=skill and (3+math.min(skill.level,8)) or 0
    if action=="skill" and (not skill or not effect or b.mana<cost) then
        return false,"Habilidade indisponivel ou mana insuficiente."
    end
    if action~="attack" and action~="skill" and action~="guard" and action~="flee" then
        return false,"Acao invalida."
    end
    b.turn=b.turn+1
    local damage,guard=0,false
    local log={}
    if action=="flee" then
        if rng(1,100)<=65 then b.status="fled";b.log="Fuga bem-sucedida.";return true,b.log end
        log[#log+1]="Fuga falhou."
    elseif action=="guard" then
        guard=true
        b.mana=math.min(b.maxMana,b.mana+math.max(3,math.floor(p.mana/2)))
        log[#log+1]="Defesa e recuperacao de mana."
    elseif action=="attack" then
        damage=math.max(1,p.strength+math.floor(p.skill/2)+rng(0,3))
    else
        b.mana=b.mana-cost
        b.uses[p.activeAbility]=(b.uses[p.activeAbility] or 0)+1
        if effect=="heal" then
            local heal=7+p.mana+skill.level*3
            b.hp=math.min(b.maxHp,b.hp+heal)
            log[#log+1]="Cura aplicada."
        elseif effect=="guard" then
            guard=true
            damage=math.max(1,math.floor(p.strength/2)+skill.level)
        elseif effect=="focus" then
            damage=p.strength+skill.level*2+3
        else
            damage=p.strength+p.mana+skill.level*3
        end
    end
    if damage>0 then
        damage=damage+b.gear.attack
        e.hp=math.max(0,e.hp-damage)
        log[#log+1]="Dano: "..damage.."."
    end
    if action~="flee" then
        for _,ally in ipairs(b.team) do
            if ally.hp>0 and e.hp>0 then
                local a=ally.person
                local s=a.activeAbility and a.abilities[a.activeAbility]
                local effect=M.effect(a)
                local cost=s and (3+math.min(s.level,8)) or 0
                local hit=math.max(1,a.strength+math.floor(a.skill/2)+ally.gear.attack+rng(0,3))
                if s and ally.mana>=cost and effect=="heal" and b.hp<b.maxHp*0.65 then
                    ally.mana=ally.mana-cost
                    ally.uses[a.activeAbility]=(ally.uses[a.activeAbility] or 0)+1
                    b.hp=math.min(b.maxHp,b.hp+7+a.mana+s.level*3)
                    hit=0;log[#log+1]=a.name.." curou o lider."
                elseif s and ally.mana>=cost and (effect=="attack" or effect=="focus") then
                    ally.mana=ally.mana-cost
                    ally.uses[a.activeAbility]=(ally.uses[a.activeAbility] or 0)+1
                    hit=hit+a.mana+s.level*2
                end
                if hit>0 then
                    e.hp=math.max(0,e.hp-hit)
                    log[#log+1]=a.name.." causou "..hit.." de dano."
                end
            end
        end
    end
    if e.hp==0 then
        b.index=b.index+1
        log[#log+1]=e.name.." derrotado."
        if b.index>#b.enemies then
            b.status="won";b.log=table.concat(log," ");return true,b.log
        end
        -- No free attack by the next enemy on the same turn.
    else
        local targets={b}
        for _,ally in ipairs(b.team) do if ally.hp>0 then targets[#targets+1]=ally end end
        local target=#targets>1 and targets[rng(1,#targets)] or b
        local hit=math.max(1,e.attack+rng(0,3)-math.floor(target.person.endurance/4)-target.gear.defense)
        if target==b and guard then hit=math.max(1,math.floor(hit/3)) end
        target.hp=math.max(0,target.hp-hit)
        log[#log+1]=target.person.name.." recebeu "..hit.." de dano."
        if b.hp==0 then b.status="lost" end
    end
    if b.turn>=160 and b.status=="active" then b.status="fled";log[#log+1]="Expedicao interrompida por exaustao." end
    b.log=table.concat(log," ")
    return true,b.log
end
function M.auto(b,rng)
    while b.status=="active" do
        local p=b.person
        local skill=p.activeAbility and p.abilities[p.activeAbility]
        local effect=M.effect(p)
        local can=skill and effect and b.mana>=3+math.min(skill.level,8)
        local action="attack"
        if can and effect=="heal" and b.hp<b.maxHp*0.55 then action="skill"
        elseif b.hp<b.maxHp*0.2 then action="flee"
        elseif can and (effect=="attack" or effect=="focus") then action="skill"
        end
        M.step(b,action,rng)
    end
    return b.status
end
function M.practice(b)
    for name,count in pairs(b.uses) do A.practice(b.person,name,count*8) end
    for _,ally in ipairs(b.team) do for name,count in pairs(ally.uses) do A.practice(ally.person,name,count*8) end end
end
return M
