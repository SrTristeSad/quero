-- Configuracao provisoria, independente da interface.
local M={}
M.classes={
    {name="Guardiao",skills={"Barreira","Reforco"}},
    {name="Duelista",skills={"Corte de energia","Passo veloz"}},
    {name="Arcanista",skills={"Pulso arcano","Escudo arcano"}},
    {name="Curandeiro",skills={"Restauracao","Purificacao"}},
    {name="Artifice",skills={"Encantamento","Reparo"}},
    {name="Coletor",skills={"Deteccao","Extracao"}}
}
M.affinities={"Fogo","Gelo","Terra","Vento","Luz","Sombra","Neutra"}
M.talents={{name="Comum",factor=1},{name="Promissor",factor=1.15},{name="Excepcional",factor=1.35}}
function M.awaken(p,rng)
    if p.age and p.age<18 then return false,"Despertar adulto neste prototipo." end
    if p.awakened then return false,"Ja despertou." end
    rng=rng or math.random
    local class=M.classes[rng(1,#M.classes)]
    local roll=rng(1,100)
    local talent=M.talents[roll<=65 and 1 or (roll<=95 and 2 or 3)]
    p.awakened=true
    p.class=class.name
    p.affinity=M.affinities[rng(1,#M.affinities)]
    if p.genetics then
        for _,t in ipairs(M.talents) do if t.factor==p.genetics.factor then talent=t end end
        p.affinity=p.genetics.affinity or p.affinity
    end
    p.talent=talent.name
    p.talentFactor=talent.factor
    p.level,p.xp,p.rank=1,0,nil
    p.strength,p.mana,p.endurance=5,rng(5,12),5
    p.abilities={}
    M.learn(p,class.skills[1])
    return true,"Despertou como "..p.class.."."
end
function M.learn(p,name)
    if not p.awakened then return false,"Nao despertou." end
    local known=false
    for _,class in ipairs(M.classes) do
        for _,skill in ipairs(class.skills) do if skill==name then known=true end end
    end
    if not known or p.abilities[name] then return false,"Habilidade invalida ou conhecida." end
    p.abilities[name]={level=1,xp=0}
    if not p.activeAbility then p.activeAbility=name end
    return true
end
function M.practice(p,name,amount)
    local ability=p.abilities and p.abilities[name]
    if not ability or type(amount)~="number" or amount<0 or amount>=math.huge or amount~=amount then return false end
    ability.xp=ability.xp+amount
    while ability.xp>=ability.level*30 do
        ability.xp=ability.xp-ability.level*30
        ability.level=ability.level+1
    end
    return true
end
function M.available(p)
    local names={}
    for _,class in ipairs(M.classes) do
        for _,name in ipairs(class.skills) do
            if not p.abilities[name] then names[#names+1]=name end
        end
    end
    return names
end
return M
