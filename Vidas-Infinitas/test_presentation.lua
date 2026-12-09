local M=require('presentation')
math.randomseed(1010)
local s=M.new()
assert(s.appearance.skin>=1 and s.appearance.skin<=6)
local prev=s.appearance.skin; local actions=s.actions
assert(M.act(s,'appearance','skin'))
assert(s.appearance.skin~=prev and s.actions==actions)
assert(not M.act(s,'appearance','unknown'))
s.edu=16; M.refresh(s); assert(s.achievements.school)
local parents,children=M.family(s); assert(#parents==2 and #children==0)
local copy=M.decode(M.encode(s)); assert(copy.appearance.skin==s.appearance.skin and copy.achievements.school)
local old=require('enterprise').new(); assert(M.decode(M.encode(old)).appearance)
s.age=30; s.money=50000; s.npcs[3].age=30; s.npcs[3].bond=95; M.relationship(s,3).trust=95
assert(M.act(s,'date',3)); assert(M.act(s,'child',3))
local child=s.npcs[4]; local look=child.appearance.skin
s.alive=false; s.actions=0
assert(M.succeed(s,4)); assert(s.appearance.skin==look and s.achievements.family)
print('PASS: appearance, achievements, family, migration and succession')
