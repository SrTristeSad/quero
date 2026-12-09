local M=require('social')
math.randomseed(444)
local s=M.new(); assert(#s.socialProfile.interests==2 and s.social.year==0)
local n=s.npcs[3]; local r=M.relationship(s,3)
s.money=5000
assert(M.act(s,'gift',3)); assert(s.money==4900 and #r.memories==1)
local before=r.tension; assert(M.act(s,'disagree',3)); assert(r.tension>before)
assert(M.act(s,'apologize',3)); assert(r.tension<20)
assert(not M.act(s,'activity',3))
assert(M.advance(s)); assert(s.social.year==1)
local copy=M.decode(M.encode(s)); assert(copy.social.year==1 and #M.relationship(copy,3).memories>=3)
local old=require('wellness').new(); assert(M.decode(M.encode(old)).social.year==0)
local a=M.new(); a.age=25; a.money=10000; a.npcs[3].age=25; a.npcs[3].bond=95
local partner=M.relationship(a,3); partner.trust=90; partner.affinity=95
assert(M.act(a,'date',3)); assert(M.act(a,'child',3))
local child=a.npcs[4]; local heirId=child.uid; local heirGoal=child.socialProfile.goal
a.alive=false; a.actions=0
assert(M.succeed(a,4)); assert(a.uid==heirId and a.socialProfile.goal==heirGoal)
for run=1,100 do local x=M.new()
 while x.alive do
  M.act(x,'talk',3); M.act(x,'activity',3); M.act(x,'rest'); assert(M.advance(x))
  for _,r in pairs(x.social.links) do
   assert(r.trust>=0 and r.trust<=100 and r.tension>=0 and r.tension<=100 and #r.memories<=8)
  end
  assert(M.decode(M.encode(x)))
 end
end
print('PASS: social interactions, memory, migration, succession and 100 lives')
