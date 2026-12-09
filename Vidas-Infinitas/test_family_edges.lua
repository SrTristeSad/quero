local M=require('family')
math.randomseed(1201)
local s=M.new()
s.age=30; s.money=10000; s.npcs[3].age=30; s.npcs[3].bond=95
assert(M.act(s,'date',3)); assert(M.act(s,'marry',3)); assert(M.act(s,'child',3))
local mate=s.npcs[3]; s.alive=false; s.actions=0
assert(M.succeed(s,4)); assert(mate.mate==0 and not mate.married)
assert(M.decode(M.encode(s)))
local a=M.new(); a.npcs[1].age=104; a.npcs[1].health=100
assert(M.advance(a)); assert(not a.npcs[1].alive and a.npcs[1].age==105)
local b=M.new(); b.npcs[3].alive=false; b.npcs[3].mate=b.npcs[2].uid
assert(M.advance(b)); assert(b.npcs[2].mate==b.npcs[1].uid)
print('PASS: succession cleanup, reciprocal spouse, NPC age limit')
