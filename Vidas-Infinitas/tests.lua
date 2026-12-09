local M=require('sim')
math.randomseed(12345)
local s=M.new(); assert(s.age==6 and s.actions==3)
assert(M.act(s,'study')); assert(not M.act(s,'study')); assert(s.edu==1)
assert(M.act(s,'rest')); assert(M.act(s,'exercise')); assert(not M.act(s,'rest'))
assert(M.advance(s)); assert(s.age==7 and s.actions==3 and not s.studied)
assert(not M.act(s,'job',1)); assert(not M.act(s,'date',3))
local copy=M.decode(M.encode(s)); assert(copy and copy.name==s.name and copy.npcs[1].name==s.npcs[1].name)
assert(not M.decode('return os.execute("bad")'))
for run=1,100 do
 local life=M.new()
 while life.alive do
  if life.health<80 and life.money>=150 then M.act(life,'doctor') end
  M.act(life,'study'); M.act(life,'exercise'); M.act(life,'rest')
  M.advance(life)
  assert(life.health>=0 and life.health<=100 and life.money>=0 and life.age<=105)
  local c=M.decode(M.encode(life)); assert(c and c.age==life.age and c.alive==life.alive)
 end
end
local a=M.new(); a.age=22; a.edu=16; a.intel=80; a.money=10000; a.npcs[3].age=22; a.npcs[3].bond=90
assert(M.act(a,'job',5)); assert(M.act(a,'date',3)); assert(M.act(a,'child',3)); assert(#a.npcs==4 and a.money==8000)
assert(M.advance(a)); assert(a.money>8000 and a.npcs[4].age==1)
print('PASS: 100 complete lives, actions, jobs, relationships, family, savings and save round-trip')
