local M=require('economy')
math.randomseed(321)
local s=M.new()
assert(not M.available(s,'buy','house'))
s.age=25; s.money=150000; s.edu=12; s.intel=90
assert(M.act(s,'job',5))
assert(M.act(s,'buy','house'))
assert(M.act(s,'buy','car'))
assert(s.money==36000 and M.netWorth(s)==135000)
assert(M.advance(s)); assert(s.economy.yearsWorked==1)
assert(M.act(s,'loan')); assert(s.economy.debt==5000)
assert(M.act(s,'repay')); assert(s.economy.debt==0)
assert(M.act(s,'buy','business'))
assert(M.advance(s))
assert(M.act(s,'sell','car')); assert(not s.economy.assets.car)
local saved=M.decode(M.encode(s)); assert(saved and saved.economy.assets.house and saved.economy.assets.business)
local old=require('family').new(); assert(M.decode(M.encode(old)).economy.debt==0)
s.age=65; s.economy.yearsWorked=10; s.actions=3
assert(M.act(s,'retire')); assert(s.job==0 and s.economy.retired)
assert(not M.act(s,'job',2))
assert(M.advance(s)); assert(s.economy.lastIncome>=18000)
local a=M.new(); a.age=30; a.money=160000; a.npcs[3].age=30; a.npcs[3].bond=95
assert(M.act(a,'date',3)); assert(M.act(a,'child',3)); assert(M.act(a,'buy','house'))
a.alive=false; a.actions=0; a.economy.debt=5000
local worth=M.netWorth(a); assert(not M.succeed(a,1)); assert(M.netWorth(a)==worth)
assert(M.succeed(a,4)); assert(a.money==worth and a.economy.debt==0 and not a.economy.assets.house)
local b=M.new(); b.age=30; b.money=0; b.economy.debt=5000
assert(M.advance(b)); assert(b.economy.debt==5400)
for i=1,100 do
 local life=M.new()
 while life.alive do
  M.act(life,'study'); M.act(life,'job',2)
  M.act(life,'buy','business')
  M.advance(life)
  assert(life.money>=0 and life.economy.debt>=0)
  assert(M.decode(M.encode(life)))
 end
end
print('PASS: economy, credit, retirement, estate, migration and 100 lives')
