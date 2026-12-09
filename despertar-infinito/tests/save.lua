local M=require('src.save')
local storage={}
local fs={read=function(p) return storage[p] end,write=function(p,v) storage[p]=v;return true end,getInfo=function(p) return storage[p] and {} end}
local p={name='A',age=18,relations={[2]={affinity=20}},money=0}
local ally={name='B'}
local s={version=1,player=p,npcs={ally},world={month=0},market={},cities={},guilds={},families={archive={p}},generation=1,rng='test',battle={person=p,status='active',team={{person=ally}}}}
assert(M.write(fs,1,s))
local a=M.load(fs,1)
assert(a.player==a.battle.person and a.npcs[1]==a.battle.team[1].person and a.player==a.families.archive[1])
assert(a.player.relations[2].affinity==20)
s.world.month=1;assert(M.write(fs,1,s))
local b,seq=M.load(fs,1);assert(b.world.month==1 and seq==2)
assert(M.write(fs,1,s));local _,same=M.load(fs,1);assert(same==2)
storage['slot-1-b.dat']='corrupted';assert(M.load(fs,1).world.month==0)
assert(M.write(fs,1,s));assert(M.load(fs,1).world.month==1)
storage['slot-1-a.dat']='bad';storage['slot-1-b.dat']='bad'
assert(not M.write(fs,1,s));assert(not M.load(fs,1))
assert(M.write(fs,2,s));assert(M.load(fs,2).world.month==1)
assert(not pcall(M.decode,'os.execute("bad")'))
assert(not pcall(M.decode,'o1:1:s1:xr9:'))
assert(not pcall(M.encode,{x=math.huge}))
local cycle={};cycle.self=cycle;local restored=M.decode(M.encode(cycle));assert(restored.self==restored)
print('OK: graph references, numeric IDs, slots, recovery, deduplication and data-only parsing')
