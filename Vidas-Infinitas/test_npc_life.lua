local M=require('npc_life')
math.randomseed(1301)
local s=M.new(); local n=s.npcs[1]; local a=M.npcLife(s,1)
assert(s.npcLifeEnabled and a.job>0 and a.rank==1)
n.age=65; n.money=0; n.health=100
assert(M.advance(s)); assert(a.retired and n.job=='Aposentado(a)' and a.lastIncome==18000)
assert(a.lastCost>0 and n.money>=0)
local copy=assert(M.decode(M.encode(s))); assert(copy.npcs[1].autonomy.retired)
local old=require('parenting').new(); assert(M.decode(M.encode(old)).npcs[1].autonomy)
local b=M.new(); b.age=30; b.money=10000
assert(M.act(b,'adopt',2)); local idx=#b.npcs
local child=b.npcs[idx]; assert(child.autonomy)
child.age=30; child.job='Atendente'; child.autonomy.job=2; child.autonomy.rank=2; child.autonomy.yearsWorked=6
b.alive=false; b.actions=0; assert(M.succeed(b,idx)); assert(b.job==2 and b.career.rank==2 and b.economy.yearsWorked==6)
for run=1,10 do
 local x=M.new()
 while x.alive do
  local e=M.pending(x); if e then for i,o in ipairs(e.options) do if o.enabled then assert(M.choose(x,i)); break end end end
  M.act(x,'rest'); assert(M.advance(x))
  for _,n in ipairs(x.npcs) do assert(n.money>=0 and n.autonomy.debt>=0 and n.autonomy.rank>=1 and n.autonomy.rank<=3 and #n.autonomy.history<=8) end
  assert(M.decode(M.encode(x)))
 end
end
print('PASS: NPC retirement, finance, migration, succession and ten simulated lives')
