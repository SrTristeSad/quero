local M=require('wellness')
math.randomseed(551)
local s=M.new(); assert(s.wellness.energy==75)
assert(not M.act(s,'habit','smoking'))
assert(M.act(s,'routine',{key='sleep',level=3}))
assert(not M.act(s,'routine',{key='sleep',level=3}))
assert(M.act(s,'rest')); assert(s.wellness.energy==93)
assert(M.advance(s)); assert(s.wellness.energy==100)
s.age=25; s.money=10000; s.actions=3
assert(M.act(s,'routine',{key='nutrition',level=3}))
assert(M.annualCost(s)==600)
assert(M.act(s,'habit','smoking')); assert(s.wellness.smoking==20)
assert(M.act(s,'support','smoking')); assert(s.wellness.smoking==0)
s.actions=3; s.wellness.conditions.chronic={years=1,controlled=false}
assert(M.act(s,'treat','chronic')); assert(s.wellness.conditions.chronic.controlled)
assert(not M.act(s,'treat','chronic'))
local old=require('career').new(); assert(M.decode(M.encode(old)).wellness.energy==75)
local copy=M.decode(M.encode(s)); assert(copy.wellness.conditions.chronic.controlled)
for run=1,100 do
 local x=M.new()
 while x.alive do
  M.act(x,'study'); M.act(x,'rest'); M.act(x,'relax')
  assert(M.advance(x))
  for _,key in ipairs({'energy','food','clean','mood','stress','smoking','drinking'}) do assert(x.wellness[key]>=0 and x.wellness[key]<=100) end
  assert(x.money>=0 and x.economy.debt>=0 and M.decode(M.encode(x)))
 end
end
print('PASS: routine, habits, treatment, migration and 100 lives')
