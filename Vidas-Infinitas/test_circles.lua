local M=require('circles')
math.randomseed(1801)
local s=M.new(); s.age=25; s.money=10000
local n=s.npcs[3]; n.age=25; n.bond=70; M.relationship(s,3).trust=70
local price=M.clubCost(s,1); local before=s.money
assert(M.act(s,'club_join',1)); assert(s.money==before-price and s.circles.memberships[1])
assert(not M.available(s,'club_join',1))
assert(M.act(s,'club_meet',1)); assert(s.circles.meetings==1 and not M.available(s,'club_meet',1))
assert(M.act(s,'circle_add',3)); assert(#M.circleRoster(s)==1 and not M.available(s,'circle_party'))
assert(M.act(s,'club_leave',1)); assert(not s.circles.memberships[1])
s.actions=3; assert(M.act(s,'meet')); local i=#s.npcs; local friend=s.npcs[i]
friend.bond=70; M.relationship(s,i).trust=70
assert(M.act(s,'circle_add',i)); assert(M.act(s,'circle_party')); assert(s.circles.parties==1)
assert(not M.available(s,'circle_party'))
local copy=assert(M.decode(M.encode(s))); assert(#M.circleRoster(copy)==2 and copy.circles.parties==1)
copy.events.pending={id='circle_invite',target=copy.npcs[3].uid}
assert(M.choose(copy,1)); assert(copy.circles.invites==1)
copy.npcs[3].alive=false; copy=assert(M.decode(M.encode(copy))); assert(#M.circleRoster(copy)==1)
local old=require('romance').new(); assert(M.decode(M.encode(old)).circles)
print('PASS: membership, meetings, friendship circles, parties, invitations and migration')
