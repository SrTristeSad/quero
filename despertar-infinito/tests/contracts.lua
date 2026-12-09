local Q=require("src.contracts")
local P=require("src.progression")
local D=require("src.portals")
local City=require("src.cities")
local Save=require("src.save")
local function low(a,b) return a end
local p=P.new("A");p.socialId=1;p.cityId=1;p.money=100
local npc=P.new("B");npc.socialId=2;npc.cityId=1
local cities=City.new()
local w=D.new();w.cityIds={1}
local d=D.spawn(w,low,1)
local s=Q.new();Q.refresh(s,cities,w,low)
local function get(kind)
 for _,c in ipairs(s.list) do if c.cityId==1 and c.kind==kind then return c end end
end
local job=get("service");assert(Q.accept(s,p,job,w))
assert(not Q.accept(s,npc,job,w))
assert(not Q.accept(s,p,get("materials"),w))
assert(Q.deliver(s,p,w,cities.list[1]) and p.money==165 and p.careerXP==1)
assert(not Q.deliver(s,p,w,cities.list[1]))
local mat=get("materials");assert(Q.accept(s,p,mat,w))
assert(not Q.deliver(s,p,w,cities.list[1]))
p.inventory={[mat.material]=mat.count}
assert(Q.deliver(s,p,w,cities.list[1]) and p.inventory[mat.material]==0)
local c=get("portal");assert(Q.accept(s,p,c,w))
s=Save.decode(Save.encode(s))
local b=assert(D.start(w,p,d.id));b.status="won"
assert(D.finish(w,b,low))
local old=p.money;assert(Q.onClear(s,w,{p,npc},d.id)==p and p.money==old+c.reward)
assert(not Q.onClear(s,w,{p,npc},d.id))
Q.refresh(s,cities,w,low)
local task=get("service");assert(Q.accept(s,p,task,w))
w.month=task.expires;Q.tick(s,w,{p,npc})
assert(not Q.active(s,p) and s.completed==3 and s.failed>0)
print("OK: shared claims, deadlines, delivery, portal rewards and save")
