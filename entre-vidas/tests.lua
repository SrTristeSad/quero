local sim=require("sim")
math.randomseed(10)
local s=sim.new("Homem","Heterossexual")
assert(s.age==18 and s.energy==3 and sim.link(s,1,2).kind=="Casamento")
assert(sim.act(s,"work") and s.money==750)
local function interested(n)
 n.trust=100;n.attraction=100;n.orientation="Bissexual";n.curiosity=100;n.loyalty=0;n.boundary=45
end
interested(s.people[1]);s.people[1].orientation="Heterossexual"
assert(sim.act(s,"flirt",1) and s.people[1].interest)
assert(sim.act(s,"date",1) and sim.link(s,0,1).secret)
assert(not sim.act(s,"work"))
-- Force discovery and check it is applied just once.
local real=math.random
math.random=function(a,b) if not a then return 0 end;if b then return a end;return 1 end
sim.advance(s);assert(s.energy==3 and not sim.link(s,0,1).secret and s.reputation==58)
local rep=s.reputation;sim.advance(s);assert(s.reputation==rep)
math.random=real
-- Two concurrent links, selective breakup, no orientation gate on player.
interested(s.people[3])
assert(sim.act(s,"flirt",3));assert(sim.act(s,"date",3))
assert(#sim.connections(s,0)==2 and sim.link(s,0,3).secret)
assert(sim.act(s,"stop",1));assert(not sim.link(s,0,1) and sim.link(s,0,3))
s.people[3].openness=100;s.people[3].trust=100
assert(sim.act(s,"open",3));assert(sim.link(s,0,3).agreement=="open")
sim.advance(s)
local p=s.people[2];p.trust=0;p.attraction=0;p.boundary=90
assert(sim.act(s,"flirt",2) and p.cooldown==3)
assert(not sim.act(s,"flirt",2))
-- Autonomous NPC couple with no player romance.
local a=sim.new("Mulher","Heterossexual")
a.people[3].orientation="Bissexual";a.people[4].orientation="Bissexual"
math.random=function(x,y) if not x then return 0 end;if y then return x end;return 1 end
sim.advance(a);math.random=real
assert(sim.link(a,3,4) and #sim.connections(a,0)==0)
for seed=1,50 do
 math.randomseed(seed);local life=sim.new("Homem","Indefinida")
 for week=1,156 do
  sim.advance(life)
  local seen={}
  for _,r in ipairs(life.links) do
   assert(r.a~=r.b and r.quality>=0 and r.quality<=100)
   local k=math.min(r.a,r.b)..":"..math.max(r.a,r.b)
   assert(not seen[k]);seen[k]=true
  end
 end
 assert(life.age==21 and life.energy==3)
end
print("OK: relationships, discovery, agreements, refusal, NPC autonomy, 50 simulations")
