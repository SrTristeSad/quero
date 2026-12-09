local M=require('presentation')
math.randomseed(1101)
assert(M.eventCount>=20)
local function pick(s)
 local e=M.pending(s)
 if e then for i,o in ipairs(e.options) do if o.enabled then assert(M.choose(s,i)); return end end; error('no enabled choice') end
end
local s=M.new(); s.age=8; s.health=100; s.events.pending={id='school_team',target=0}
local before=s.career.skills.communication
assert(M.choose(s,1)); assert(s.career.skills.communication==math.min(100,before+8))
assert(#s.events.scheduled==1 and s.events.scheduled[1].year==s.social.year+2)
s=assert(M.decode(M.encode(s)))
assert(M.advance(s)); pick(s)
assert(M.advance(s)); assert(M.pending(s).id=='team_final')
assert(M.choose(s,1)); assert(not M.pending(s))
local b=M.new(); b.age=30; b.money=5000; b.health=100; b.economy.assets.business=true
b.events.pending={id='business_order',target=0}
assert(M.choose(b,1)); assert(b.money==3000)
b.economy.assets.business=nil
assert(M.advance(b)); assert(M.pending(b).id=='business_result')
local money=b.money; assert(M.choose(b,1)); assert(b.money==money+800)
local c=M.new(); c.age=16; c.events.pending={id='teen_project',target=0}
assert(M.choose(c,1)); assert(#c.events.scheduled==1)
assert(M.decode(M.encode(c)))
local d=M.new(); d.age=70; d.events.pending={id='elder_mentor',target=0}
assert(M.choose(d,3))
print('PASS: stage events, persistent story chains, business closure, elder decisions')
