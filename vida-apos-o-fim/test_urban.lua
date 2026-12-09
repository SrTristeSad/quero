local U=require('urban')
local silent=function() end
local s={day=100,materials=200,water=100,medicine=3,people={},family={children={}},climate={hygiene=50},
    urban=U.new(),settlement={founded=0,housing=3,defense=2},school={level=1},tech={level=2}}
assert(not U.action(s,'promote',silent))
s.settlement.founded=1
for i=1,7 do s.people[i]={id=i,status='camp',health=100,name='NPC '..i} end
assert(U.population(s)==8 and U.ready(s))
assert(U.action(s,'promote',silent) and s.urban.tier==2 and s.materials==184)
assert(U.action(s,'district',silent) and U.extra(s)==4)
assert(U.action(s,'district',silent) and U.extra(s)==8)
assert(not U.action(s,'district',silent))
assert(U.action(s,'sanitation',silent))
assert(U.action(s,'clinic',silent))
assert(U.action(s,'warehouse',silent))
assert(U.raidLoss(s,3)==2)
s.people[1].health=50
U.daily(s,silent)
assert(s.water==98 and s.medicine==2 and s.climate.hygiene==55 and s.people[1].health==60 and s.urban.serviceDays==1)
assert(not U.ready(s))
for i=8,17 do s.people[i]={id=i,status='camp',health=100,name='NPC '..i} end
s.settlement.housing=5; s.settlement.defense=4; s.school.level=2; s.tech.level=4
assert(U.ready(s) and U.action(s,'promote',silent) and s.urban.tier==3)
assert(U.action(s,'district',silent) and U.action(s,'district',silent) and U.extra(s)==16)
assert(not U.action(s,'district',silent))
assert(U.decode(U.encode(s.urban),s).tier==3)
assert(not U.decode('3|0|1|1|0|0',s))
assert(not U.decode('1|0|0|0|1|0',s))
s.water=1; s.medicine=0
U.daily(s,silent); assert(s.water==1 and s.urban.serviceDays==1)
print('PASS: promotion, housing districts, public services, resource limits and persistence')
