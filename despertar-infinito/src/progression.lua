local M = {}
local A = require("src.awakening")
M.awaken = A.awaken
local ranks = {"E", "D", "C", "B", "A", "S"}
local thresholds = {0, 10, 25, 45, 75, 120}
function M.new(name, options)
    local p={name=name, age=18, months=0, level=1, xp=0, rank="E",
        strength=5, mana=5, endurance=5, skill=1, money=0,
        awakened=true, class="Indefinida", affinity="Neutra",
        talent="Comum", talentFactor=1, abilities={}}
    if options and options.civilian then
        p.awakened=false
        p.rank,p.level,p.class,p.affinity,p.talent=nil,0,nil,nil,nil
        p.mana=0
    end
    return p
end
function M.required(level)
    return 50 + 25 * (level - 1)
end
function M.gain(person, xp)
    assert(type(xp)=="number" and xp>=0 and xp<math.huge, "XP invalida")
    if not person.awakened then return 0 end
    person.xp = person.xp + xp
    local gained=0
    while person.xp >= M.required(person.level) do
        person.xp = person.xp - M.required(person.level)
        person.level = person.level + 1
        person.strength = person.strength + 2
        person.mana = person.mana + 2
        person.endurance = person.endurance + 1
        gained=gained+1
    end
    return gained
end
function M.evaluate(person)
    if not person.awakened then return nil end
    local power = person.strength + person.mana + person.endurance - 15
    for i=#ranks,1,-1 do
        if power>=thresholds[i] then
            person.rank=ranks[i]
            return person.rank
        end
    end
end
function M.act(person, action)
    if person.dead then return false end
    if person.age<18 and action~="wait" then return false end
    if not person.awakened and (action=="train" or action=="raid") then return false end
    local factor=person.talentFactor or 1
    if action=="train" then
        person.skill=person.skill+1
        M.gain(person,math.floor(35*factor))
        A.practice(person,person.activeAbility,20)
    elseif action=="work" then
        person.money=person.money+80
        M.gain(person,math.floor(20*factor))
    elseif action=="raid" then
        -- Expeditions now require a real portal (src.portals).
        return false
    elseif action=="wait" then
        -- O tempo passa mesmo sem atividades.
    else
        return false
    end
    person.recovery=math.max(0,(person.recovery or 0)-1)
    person.months=person.months+1
    person.age=(person.baseAge or 18)+math.floor(person.months/12)
    return true
end
return M
