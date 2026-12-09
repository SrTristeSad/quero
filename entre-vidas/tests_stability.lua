-- Cross-module stability checks; no graphics required.
local E=require('economy')
local C=require('city')
local H=require('health')
local N=require('npc_life')
local P=require('preferences')
local L=require('legacy')
local function log() end
local function actor()
 local s={age=18,week=1,money=500,energy=3,people={},children={},plans={},links={},gender='Homem',orientation='Indefinida',reputation=70}
 E.init(s);C.init(s);H.init(s);P.init(s);L.ensure(s)
 return s
end
local s=actor()
assert(E.act(s,'apply',1,log));s.week=2;E.week(s,log,C.cost(s))
assert(s.money==720 and s.energy==2)
assert(E.act(s,'train',nil,log));assert(E.act(s,'apply',2,log))
s.week=3;E.week(s,log,C.cost(s));assert(s.money==1000)
local r=actor();r.money=50000
assert(C.act(r,'buyhome',1,log));assert(C.assets(r)==12000 and C.cost(r)==135)
assert(C.act(r,'move',2,log));assert(C.act(r,'sellhome',1,log))
assert(r.money==48700 and C.cost(r)==320)
local real=math.random
math.random=function(a,b) if not a then return .99 end;if b then return a end;return 1 end
local senior=actor();senior.age=80
for week=1,200 do assert(not H.tick(senior,week,log,true)) end
assert(senior.vitals.health==50 and senior.vitals.fitness==20)
senior.vitals.health=0;assert(H.tick(senior,201,log,true));assert(not senior.vitals.alive)
math.random=real
local function npc(i)
 local n={name='NPC '..i,gender='Mulher',orientation='Bissexual',age=22+i,district=C.homes[(i-1)%4+1].district,place=0,personality='Sociável',trust=50,attraction=50,curiosity=50,loyalty=70,social={impression=0}}
 H.init(n);N.init(n,i);P.init(n,i);return n
end
local weeks,ticks=0,0
for seed=1,100 do
 math.randomseed(seed)
 local world=actor()
 for i=1,24 do world.people[i]=npc(i) end
 assert(E.act(world,'apply',1,log))
 for week=2,521 do
  world.week=week;world.energy=3
  E.week(world,log,C.cost(world));N.week(world,log)
  for _,n in ipairs(world.people) do
   if n.vitals.alive then
    if week%52==1 then n.age=n.age+1 end
    H.tick(n,week,log,false);ticks=ticks+1
   end
   assert(n.life.money>=0 and n.life.debt>=0 and n.life.xp>=0)
   assert(n.life.job>=0 and n.life.job<=#E.jobs)
   assert(P.valid(n.preferences))
   assert(n.vitals.health>=0 and n.vitals.health<=100)
  end
  assert(world.money>=0 and world.finance.debt>=0 and #world.finance.history<=30)
  if world.money>=C.homes[1].price and not world.city.owned[1] then assert(C.act(world,'buyhome',1,log)) end
  if world.finance.xp>=E.jobs[math.min(#E.jobs,world.finance.job+1)].xp and world.finance.job<#E.jobs and world.energy>0 then assert(E.act(world,'apply',world.finance.job+1,log)) end
  weeks=weeks+1
 end
 assert(world.city.owned[1] and world.finance.job==5)
end
print('OK: career, property, age, '..weeks..' simulated weeks, '..ticks..' NPC health ticks')
