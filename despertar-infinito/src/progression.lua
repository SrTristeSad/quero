local M = {}
local ranks = {"E", "D", "C", "B", "A", "S"}
local thresholds = {0, 10, 25, 45, 75, 120}
function M.new(name)
    return {name=name, age=18, months=0, level=1, xp=0, rank="E",
        strength=5, mana=5, endurance=5, skill=1, money=0}
end
function M.required(level)
    return 50 + 25 * (level - 1)
end
function M.gain(person, xp)
    assert(type(xp)=="number" and xp>=0 and xp<math.huge, "XP invalida")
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
    local power = person.strength + person.mana + person.endurance - 15
    for i=#ranks,1,-1 do
        if power>=thresholds[i] then
            person.rank=ranks[i]
            return person.rank
        end
    end
end
function M.act(person, action)
    if action=="train" then
        person.skill=person.skill+1
        M.gain(person,35)
    elseif action=="work" then
        person.money=person.money+80
        M.gain(person,20)
    elseif action=="raid" then
        person.money=person.money+120
        M.gain(person,55)
    else
        return false
    end
    person.months=person.months+1
    person.age=18+math.floor(person.months/12)
    return true
end
return M
