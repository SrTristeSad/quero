local Pop=require("src.population")
local P=require("src.progression")
local Family=require("src.family")
local City=require("src.cities")
local G=require("src.guilds")
local function low(a,b) return a end
local p=P.new("Jogador",{civilian=true});p.socialId=1;p.cityId=1
local families=Family.new(2)
local cities=City.new()
local npcs={}
local arrived=Pop.fill(families,p,npcs,cities,low,true)
assert(#arrived==17 and #npcs==17)
local ids={}
for _,n in ipairs(npcs) do
 assert(not ids[n.socialId] and n.age>=18 and n.age<=60)
 ids[n.socialId]=true
 assert(n.job and n.personality and n.preference and n.parentIds)
end
for _,c in ipairs(cities.list) do assert(Pop.count(p,npcs,c.id)==6) end
local before=families.nextId
assert(#Pop.fill(families,p,npcs,cities,low,false)==2)
assert(families.nextId==before+2)
local removed=table.remove(npcs,1)
families.archive[#families.archive+1]=removed
assert(#Pop.fill(families,p,npcs,cities,low,false)==2)
assert(not ids[npcs[#npcs].socialId])
local adult=Pop.create(families,1,function(a,b) return b end)
assert(adult.age==60 and P.act(adult,"wait") and adult.age==60)
local g=G.new();local a,b=npcs[1],npcs[2];a.money=1000
P.evaluate(a)
assert(G.found(g,a,"Teste"))
b.name=a.name
assert(not G.isLeader(G.find(g,a.guildId),b))
assert(G.isLeader(G.find(g,a.guildId),a))
print("OK: renewable population, IDs, age, jobs and stable guild leadership")
