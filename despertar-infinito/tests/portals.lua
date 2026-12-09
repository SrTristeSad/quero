local P=require("src.progression")
local D=require("src.portals")
local function low(a,b) return a end
local function high(a,b) return b end
local w=D.new()
local d=D.spawn(w,low,1)
assert(d.id==1 and d.rank=="E" and d.expires==2)
local civil=P.new("Civil",{civilian=true})
assert(not D.raid(w,civil,d.id,low))
local p=P.new("Hunter")
assert(not P.act(p,"raid"))
p.strength=200
local gold=p.money
assert(D.raid(w,p,d.id,low))
assert(p.money==gold+d.reward and p.inventory[d.loot]==d.count and w.cleared==1)
assert(not D.raid(w,p,d.id,low))
local second=D.spawn(w,low,2)
assert(not D.raid(w,p,second.id,low))
local third=D.spawn(w,low,1)
local weak=P.new("Weak")
weak.strength=0;weak.endurance=0;weak.skill=0
assert(D.raid(w,weak,third.id,high))
assert(weak.recovery==2 and D.find(w,third.id))
assert(not D.raid(w,weak,third.id,low))
P.act(weak,"wait");P.act(weak,"wait")
assert(weak.recovery==0)
D.tick(w,low);D.tick(w,low)
assert(w.ruptures==2 and not D.find(w,third.id))
print("OK: portals, rewards, failure, recovery, rupture")
