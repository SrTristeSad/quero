local sim=require("sim")
math.randomseed(10)
local s=sim.new("Homem","Heterossexual")
assert(s.age==18 and s.energy==3)
assert(sim.act(s,"work") and s.money==750)
local n=s.people[1];n.trust=100;n.attraction=100;n.orientation="Heterossexual";n.curiosity=100;n.loyalty=0;n.boundary=45
assert(sim.act(s,"flirt",1) and n.romance)
assert(sim.act(s,"date",1) and s.partner==1)
assert(not sim.act(s,"work"))
sim.advance(s);assert(s.energy==3)
local p=s.people[2];p.trust=0;p.attraction=0;p.boundary=90
assert(sim.act(s,"flirt",2) and p.cooldown==3)
assert(not sim.act(s,"flirt",2))
print("OK")
