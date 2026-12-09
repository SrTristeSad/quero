local P=require("src.progression")
local G=require("src.guilds")
local D=require("src.portals")
local C=require("src.combat")
local function low(a,b) return a end
local g=G.new()
local p,a,b=P.new("P"),P.new("A"),P.new("B")
local all={p,a,b}
p.money=300
assert(G.found(g,p,"Teste") and p.money==50)
assert(G.recruit(g,p,a,all,low))
assert(not G.join(g,a,1,all))
assert(G.recruit(g,p,b,all,low))
local w=D.new()
local d=D.spawn(w,low,1)
local team=G.team(p,all,function(x) return D.allowed(x,d) end)
assert(#team==2)
assert(not D.start(w,p,d.id,{a,a}))
p.strength=200
local fight=assert(D.start(w,p,d.id,team))
assert(#fight.team==2 and C.auto(fight,low)=="won")
local total=p.money+a.money+b.money
assert(D.finish(w,fight))
assert(p.money+a.money+b.money==total+d.reward)
assert(p.inventory[d.loot]+a.inventory[d.loot]+b.inventory[d.loot]==d.count)
assert(not D.finish(w,fight))
assert(G.leave(g,p,all) and G.find(g,a.guildId).leader=="A")
print("OK: membership, recruitment, teams and reward conservation")
