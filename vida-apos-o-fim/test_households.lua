local sim=require('sim')
local H,P,F=sim.households,sim.people,sim.family
local silent=function() end
local low=function(n) return 1 end
local s=assert(sim.new(1))
s.shelter=5; s.food=1000; s.water=1000; s.materials=100
for i=1,2 do
    local n=assert(P.meet(s)); n.trait='Corajoso'; n.age=28; n.interest=1
    assert(sim.choose(s,'invite'))
end
assert(sim.settlementAction(s,'found'))
s.day=30; s.trade=sim.trade.new(s.day)
H.daily(s,silent,low)
assert(#s.households.pairs==1 and H.partner(s,1)==2)
assert(not sim.interact(s,1,'affection'))
local q=s.households.pairs[1]
s.day=120; s.trade=sim.trade.new(s.day)
H.daily(s,silent,low)
assert(q.due==400 and H.reserved(s)==1 and F.occupied(s)==3)
local restored=assert(sim.decode(sim.encode(s)))
assert(restored.households.pairs[1].due==400)
s.day=400; s.trade=sim.trade.new(s.day)
H.daily(s,silent,low)
local child=assert(s.people[3])
assert(child.age==0 and child.status=='camp' and q.due==0 and F.occupied(s)==3)
assert(H.related(s,child.id,1) and H.related(s,child.id,2))
assert(not sim.interact(s,child.id,'affection'))
assert(not sim.settlementAction(s,'assign',child.id,2))
assert(sim.decode(sim.encode(s)).households.parents[3].born==400)
s.people[1].kin=1; H.propagateKin(s); assert(child.kin==1)
s.day=400+18*365; s.trade=sim.trade.new(s.day)
P.daily(s,silent)
assert(child.age==18 and child.status=='camp')
assert(sim.decode(sim.encode(s)).people[3].age==18)
s.people[2].health=0; s.people[2].status='dead'
H.daily(s,silent,low)
assert(#s.households.pairs==0 and H.related(s,3,2))
assert(sim.decode(sim.encode(s)).households.parents[3].b==2)
print('PASS: autonomous couples, planned birth, genealogy, adulthood, persistence and separation')
