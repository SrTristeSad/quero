local M=require('fame')
math.randomseed(1601)
local s=M.new(); s.money=10000
assert(not M.act(s,'public_track',1))
s.age=25; s.actions=3
assert(M.act(s,'public_track',2))
local balance=s.money; local cost=M.publicCost(s,2)
assert(M.act(s,'release')); assert(s.money==balance-cost and #s.publicLife.works==1)
assert(s.publicLife.followers>0 and not M.available(s,'release'))
assert(M.act(s,'publicity')); assert(s.actions==0)
assert(M.advance(s)); assert(s.publicLife.lastIncome>0 and s.publicLife.works[1].years==1)
local copy=assert(M.decode(M.encode(s))); assert(copy.publicLife.works[1].quality==s.publicLife.works[1].quality)
local old=require('leisure').new(); assert(M.decode(M.encode(old)).publicLife.track==0)
local t=M.new(); t.age=25; t.money=1000; assert(M.act(t,'public_track',4)); assert(M.act(t,'release')); assert(M.advance(t))
if M.pending(t) then for i,o in ipairs(M.pending(t).options) do if o.enabled then assert(M.choose(t,i)); break end end end
if t.alive then assert(M.advance(t)); assert(t.publicLife.lastIncome==0) end
print('PASS: public careers, release, promotion, royalties, athlete settlement and migration')
