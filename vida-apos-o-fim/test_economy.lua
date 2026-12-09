local E=require('economy')
local function silent() end
local s={day=1,food=100,water=1,materials=0,medicine=0,settlement={founded=1,assignments={},defense=0},
    people={},family={children={}},economy=E.new()}
for i=1,5 do s.people[i]={id=i,age=i==5 and 12 or 28,status='camp',health=100,job='Agricultor',name='NPC '..i,food=2,water=2} end
E.plan(s)
assert(E.role(s,1)==3 and E.get(s,5)==nil)
local w=assert(E.get(s,1))
s.settlement.assignments[1]=2
assert(E.role(s,1)==2)
for i=1,30 do E.record(s,s.people[1],2,silent) end
assert(w.days==30 and w.credits==60 and E.rank(w,2)==3)
assert(E.rank(w,3)==1)
E.record(s,s.people[5],2,silent); assert(not E.get(s,5))
s.day=7; s.water=100
E.market(s,silent)
assert(s.food==99 and s.water==99 and w.credits==56)
assert(s.people[1].food==3 and s.people[1].water==3)
s.food=0; E.market(s,silent); assert(w.credits==56)
local lines=E.encode(s)
local restored,pos=E.decode(lines,1,s)
assert(restored and pos==#lines+1 and restored.workers[1].credits==56)
assert(restored.workers[1].xp[1]==30 and restored.workers[1].days==30)
assert(not E.decode({'1','1|2|99|1|1|0|0|0|0'},1,s))
assert(not E.decode({'1','5|2|0|0|0|0|0|0|0'},1,s))
-- Integration with actual settlement and serialization.
local sim=require('sim')
local v=assert(sim.new(1))
v.shelter=5; v.food=1000; v.water=1000; v.materials=100
for i=1,2 do
    local n=assert(sim.people.meet(v)); n.trait='Corajoso'; n.age=30
    assert(sim.choose(v,'invite'))
end
assert(sim.settlementAction(v,'found'))
E.plan(v)
local n=v.people[1]
local role=sim.settlement.effectiveRole(v,n.id)
assert(role>=2)
assert(sim.settlement.work(v,n,silent))
assert(E.get(v,n.id).days==1)
assert(sim.decode(sim.encode(v)).economy.workers[n.id].credits==2)
print('PASS: autonomous roles, manual priorities, skill progression, personal reserves, persistence and settlement integration')
