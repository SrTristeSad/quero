local M=require('family')
math.randomseed(42)
local s=M.new(); assert(s.generation==1 and #s.parents==2)
s.age=25; s.money=10000; s.npcs[3].age=25; s.npcs[3].bond=95
assert(M.act(s,'date',3)); assert(M.act(s,'marry',3)); assert(M.act(s,'child',3))
local child=s.npcs[4]; assert(child.parents[1]==s.uid and child.parents[2]==s.npcs[3].uid)
for k,v in pairs(child.genes) do assert(v>=0 and v<=100) end
local c=M.decode(M.encode(s)); assert(c and c.npcs[4].uid==child.uid and c.married)
s.alive=false; s.actions=0; s.money=8000; local id=child.uid; assert(M.succeed(s,4)); assert(s.uid==id and s.money==8000 and s.generation==2 and s.alive and #s.legacy==1)
assert(not M.succeed(s,4)); assert(M.decode(M.encode(s)).generation==2)
local old=require('sim').new(); assert(M.decode(M.encode(old)).generation==1)
for i=1,100 do local x=M.new(); while x.alive do assert(M.advance(x)); assert(#x.npcs<=120); local seen={[x.uid]=true}; for _,n in ipairs(x.npcs) do assert(not seen[n.uid]); seen[n.uid]=true end end end
print('PASS: family, inheritance, migration, genealogy and 100 simulated lives')
