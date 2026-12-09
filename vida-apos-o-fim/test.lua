local sim=require('sim')
math.randomseed(42)
local s=sim.new(1)
assert(s.origin=='Mecânico' and s.day==1)
assert(sim.act(s,'eat') and s.food==3 and s.hunger>85)
assert(sim.act(s,'drink') and s.water==4)
assert(sim.act(s,'build') and s.shelter==2)
assert(sim.act(s,'sleep') and s.energy==100)
s.pending=1; assert(sim.choose(s,'invite') and s.companion==1)
assert(sim.act(s,'talk') and s.trust==56)
local copy=assert(sim.decode(sim.encode(s))); assert(copy.trust==s.trust and copy.day==s.day and copy.origin==s.origin)
assert(not sim.decode('broken'))
s.health=1; s.infected=1; assert(sim.act(s,'sleep') and s.dead==1); assert(not sim.act(s,'eat'))
for seed=1,100 do
  math.randomseed(seed); local a=sim.new(seed%3+1)
  for i=1,100 do
    if a.dead==1 then break end
    if a.pending==1 then sim.choose(a,'invite') else sim.act(a,sim.actions[math.random(#sim.actions)][1]) end
    for _,k in ipairs({'health','hunger','thirst','energy','morale','trust'}) do assert(a[k]>=0 and a[k]<=100) end
    for _,k in ipairs({'food','water','medicine','materials'}) do assert(a[k]>=0) end
    assert(a.hour>=0 and a.hour<24)
  end
end
print('PASS: deterministic checks and 100 randomized simulations')
