local S=require("src.social")
local function low(a,b) return a end
local a={name="A",money=100,cityId=1,awakened=true}
local b={name="B",money=0,cityId=1,awakened=true}
local c={name="C",money=0,cityId=2,awakened=true}
S.init(a,1,low);S.init(b,2,low);S.init(c,3,low)
assert(a.interests[1]~=a.interests[2] and S.common(a,b)==2)
assert(S.interact(a,b,"talk",1,low))
assert(not S.interact(a,b,"gift",1,low) and a.money==100)
assert(not S.interact(a,c,"gift",2,low))
assert(S.interact(a,b,"gift",2,low) and a.money==75 and b.money==25)
assert(S.interact(a,b,"hobby",3,low))
assert(S.label(S.relation(b,a))=="Amizade")
assert(S.interact(a,b,"challenge",4,low))
assert(S.relation(b,a).rivalry==12)
assert(S.interact(a,b,"criticize",5,low))
assert(S.relation(a,b)~=S.relation(b,a))
for month=6,50 do assert(S.interact(a,b,"talk",month,low)) end
assert(#S.relation(b,a).memories==S.memoryLimit and S.relation(b,a).affinity==100)
S.tick({b,c},51,low)
assert(S.relation(b,c).lastMonth==51 and S.relation(c,b).lastMonth==51)
assert(S.relation(a,c).lastMonth==-1)
print("OK: directed relations, gifts, rivalry, memory bounds and NPC autonomy")
