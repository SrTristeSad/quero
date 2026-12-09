local M=require('career')
math.randomseed(987)
local s=M.new()
assert(#M.jobs==12 and s.career.rank==1)
assert(M.act(s,'study') and s.edu==1)
assert(not M.act(s,'study'))
s.age=18; s.edu=12; s.actions=3; s.studied=false; s.money=0
assert(M.act(s,'study') and s.edu==13 and s.money==0)
s.age=25; s.edu=16; s.money=5000; s.actions=3
assert(M.act(s,'train','technology'))
assert(s.career.skills.technology>0 and s.money==4650)
assert(not M.available(s,'job',12))
s.intel=90; s.charisma=100; s.career.skills.technology=100
assert(M.available(s,'job',12))
for i=1,100 do s.actions=3; if s.job==12 then break end; M.act(s,'job',12) end
assert(s.job==12 and M.monthlyPay(s)==9500)
s.actions=3; s.career.tenure=2; s.career.performance=80
assert(M.act(s,'promote') and M.monthlyPay(s)==11875)
assert(not M.act(s,'promote'))
assert(M.act(s,'work'))
local copy=M.decode(M.encode(s)); assert(copy and copy.career.rank==2 and copy.job==12)
assert(M.act(s,'quit') and s.job==0 and s.career.rank==1)
local old=require('economy').new(); assert(M.decode(M.encode(old)).career.rank==1)
for i=1,100 do local life=M.new()
 while life.alive do
  M.act(life,'study'); M.act(life,'job',2); M.act(life,'work')
  assert(M.advance(life)); assert(life.money>=0 and life.career.performance>=0 and life.career.performance<=100)
  assert(M.decode(M.encode(life)))
 end
end
print('PASS: education, skills, interviews, promotion, migration, 100 lives')
