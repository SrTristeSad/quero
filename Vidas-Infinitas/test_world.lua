local M=require('world')
math.randomseed(808)
local s=M.new()
assert(M.city(s).name=='Vila Aurora' and M.district(s).name=='Residencial')
assert(M.localSalary(s,2)==1800)
assert(not M.act(s,'move',{city=3,district=3}))
s.age=30; s.money=50000; s.job=2
local cost=M.movePrice(s,3,3)
assert(M.act(s,'move',{city=3,district=3}))
assert(s.money==50000-cost and s.job==0 and s.actions==2)
assert(M.localSalary(s,2)==2430 and M.localCost(s,1000)==1750)
assert(s.npcs[1].location.city==1)
assert(not M.act(s,'move',{city=3,district=3}))
local copy=M.decode(M.encode(s)); assert(copy.location.city==3 and copy.location.district==3 and #copy.locationHistory==1)
local old=require('events').new(); assert(M.decode(M.encode(old)).location.city==1)
s.economy.assets.house=true; assert(not M.act(s,'move',{city=4,district=1})); s.economy.assets.house=nil
s.events.pending={id='course',target=0}; assert(not M.act(s,'move',{city=4,district=1})); assert(M.choose(s,2))
for run=1,100 do
 local x=M.new()
 while x.alive do
  local e=M.pending(x)
  if e then for i,o in ipairs(e.options) do if o.enabled then assert(M.choose(x,i)); break end end end
  M.act(x,'study'); M.act(x,'rest'); M.act(x,'exercise')
  assert(M.advance(x)); assert(x.money>=0 and M.city(x) and M.district(x))
  assert(M.decode(M.encode(x)))
 end
end
print('PASS: location, relocation, regional costs, migration and 100 lives')
