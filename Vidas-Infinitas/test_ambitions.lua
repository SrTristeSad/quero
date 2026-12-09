local M=require('ambitions')
math.randomseed(1901)
local s=M.new()
assert(#M.ambitions==7 and s.ambition.active==0)
s.edu=12; local actions=s.actions
assert(M.act(s,'ambition_select',1)); assert(s.ambition.points==100 and s.actions==actions)
assert(M.act(s,'ambition_select',0)); assert(M.act(s,'ambition_select',1)); assert(s.ambition.points==100)
s.edu=16; s.career.skills.technology=60; s.career.skills.creative=80; s.career.skills.science=100
M.evaluate(s); assert(M.ambitionStatus(s,1).complete and s.ambition.points==600)
s.money=1000000; assert(M.act(s,'ambition_select',2)); assert(s.ambition.points==1200)
local copy=assert(M.decode(M.encode(s))); assert(copy.ambition.points==1200 and M.ambitionStatus(copy,1).complete)
s.events.pending={id='school',target=0}; assert(not M.act(s,'ambition_select',3)); s.events.pending=false
s.age=30; s.actions=3; assert(M.act(s,'adopt',1)); local idx=#s.npcs
s.alive=false; s.actions=0; assert(M.succeed(s,idx)); assert(s.ambition.points==0 and s.ambition.archive[1].points==1200)
assert(M.decode(M.encode(require('circles').new())).ambition.active==0)
print('PASS: optional ambitions, milestone rewards, save migration and legacy')
