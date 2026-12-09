local M=require('events')
math.randomseed(707)
local s=M.new()
s.age=25; s.money=1000
s.events.pending={id='family_help',target=s.npcs[1].uid}
local before=s.npcs[1].money
assert(M.pending(s).options[1].enabled)
assert(not M.advance(s) and not M.act(s,'rest'))
assert(not M.choose(s,4))
local copy=M.decode(M.encode(s)); assert(M.pending(copy).id=='family_help')
assert(M.choose(s,1)); assert(s.money==200 and s.npcs[1].money==before+800)
assert(#s.events.scheduled==1 and #s.events.history==1)
assert(not M.choose(s,1))
s.events.pending={id='course',target=0}; s.money=0
assert(not M.pending(s).options[1].enabled and not M.choose(s,1))
assert(M.choose(s,2))
assert(M.advance(s)); assert(#s.events.scheduled==0)
local old=require('social').new(); assert(M.decode(M.encode(old)).events.resolved==0)
for run=1,100 do
 local x=M.new()
 while x.alive do
  local e=M.pending(x)
  if e then
   local chosen=false
   for i,o in ipairs(e.options) do if o.enabled then assert(M.choose(x,i)); chosen=true; break end end
   assert(chosen)
  end
  M.act(x,'study'); M.act(x,'rest'); M.act(x,'exercise')
  assert(M.advance(x)); assert(x.money>=0 and #x.events.history<=40)
  assert(M.decode(M.encode(x)))
 end
end
print('PASS: events, choices, delayed consequences, migration and 100 lives')
