local M=require('romance')
math.randomseed(1701)
local s=M.new(); s.age=25; s.money=10000
local n=s.npcs[3]; n.age=25; n.bond=95
local r=M.relationship(s,3); r.trust=95; r.tension=0
assert(not M.available(s,'romance_outing',{index=1,style=1}))
assert(not M.available(s,'date',3))
assert(M.act(s,'romance_preference',5)); assert(not M.available(s,'romance_outing',{index=3,style=1}))
assert(M.act(s,'romance_preference',1))
local oldRandom=math.random
math.random=function() return 1 end
assert(M.act(s,'romance_outing',{index=3,style=n.romanceProfile.style}))
math.random=oldRandom
assert(M.romanceInfo(s,3).dates==1 and M.romanceInfo(s,3).interest==60)
assert(M.act(s,'date',3)); assert(s.partner==3)
assert(M.act(s,'marry',3)); assert(s.married)
local copy=assert(M.decode(M.encode(s))); assert(M.romanceInfo(copy,3).dates==1)
s.actions=3; assert(M.act(s,'breakup',3)); r.trust=80; r.tension=0
assert(M.act(s,'restore_friendship',3)); assert(n.relation=='Amizade' and M.romanceInfo(s,3).dates==0)
local old=require('fame').new(); assert(M.decode(M.encode(old)).romance)
print('PASS: adult eligibility, reciprocity, dates, marriage, reconciliation and migration')
