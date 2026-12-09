local R=require('routes')
local silent=function() end
local s={people={},family={children={}},day=1,food=100,water=100,materials=20,settlement={founded=1,defense=0},routes=R.new(),factions={},territory={regions={}}}
for i=1,3 do
    s.factions[i]={known=1,pact=1,population=12,food=100,water=100,defense=0}
    s.territory.regions[i]={tension=0}
end
assert(R.action(s,1,'open',silent))
assert(s.materials==16 and s.routes.links[1].nextDay==2)
s.day=2; R.daily(s,silent)
local q=s.routes.links[1]
assert(q.due==4 and s.water==97 and s.materials==15 and s.factions[1].food==95)
assert(s.food==100 and s.factions[1].water==100)
assert(R.decode(R.encode(s.routes),s).links[1].due==4)
s.territory.regions[1].tension=80
s.day=4; R.daily(s,silent)
assert(q.delayed==1 and q.due==5 and s.food==100)
s.day=5; R.daily(s,silent)
assert(q.deliveries==1 and q.nextDay==12 and s.food==105 and s.factions[1].water==103)
s.day=12; R.daily(s,silent)
assert(q.due==14)
s.factions[1].pact=0
s.day=13; R.daily(s,silent)
assert(q.active==0 and q.failures==1 and s.water==97 and s.factions[1].food==95)
assert(not R.action(s,1,'open',silent))
assert(R.action(s,2,'open',silent))
s.day=14; R.daily(s,silent)
assert(s.routes.links[2].due==16 and s.food==102)
assert(R.action(s,2,'close',silent))
assert(s.food==105 and s.factions[2].water==100)
assert(R.action(s,3,'open',silent))
s.food=1; s.day=15; R.daily(s,silent)
assert(s.routes.links[3].nextDay==18 and s.routes.links[3].failures==1)
assert(R.decode(R.encode(s.routes),s))
assert(not R.decode('0|1',s))
print('PASS: route opening, cargo escrow, delayed delivery, cancellation, reserves and persistence')
