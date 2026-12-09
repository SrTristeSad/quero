local Life=require("src.lifecycle")
local P=require("src.progression")
local F=require("src.family")
local G=require("src.guilds")
local function low(a,b) return a end
local function high(a,b) return b end
local p,h,sp=P.new("Parent"),P.new("Heir"),P.new("Spouse")
p.socialId=1;h.socialId=2;sp.socialId=3
p.childIds={2};h.parentIds={1};p.partnerId=3;sp.partnerId=1
p.age=105;p.money=500;p.debt=50;p.inventory={Cristal=3};p.gear={blade=true}
p.homes={[1]="apartment"};p.businesses={[1]="shop"}
h.money=100;h.level=2;h.rank="E";h.homes={[1]="house"}
local f=F.new(4);local g=G.new()
assert(G.join(g,p,1,{p,h,sp}))
local events=Life.sweep(f,g,{p,h,sp},1,high)
assert(#events==1 and p.dead and p.heirId==2 and #f.archive==1)
assert(h.money==850 and h.inventory.Cristal==3 and h.gear.blade)
assert(h.homes[1]=="house" and h.businesses[1]=="shop")
assert(h.level==2 and h.rank=="E" and p.money==0 and not p.guildId)
assert(not sp.partnerId and sp.romanticStatus=="Viuvo")
assert(F.find(f,{h,sp},1)==p and not P.act(p,"work"))
assert(#Life.sweep(f,g,{p,h,sp},2,low)==0)
local D=require("src.portals")
local w=D.new();w.mortality=true
local d=D.spawn(w,low,1)
local b=assert(D.start(w,h,d.id))
b.status="lost";b.hp=0
assert(D.finish(w,b,low) and h.fatalCause)
assert(not D.allowed(h,d))
assert(#Life.sweep(f,g,{h,sp},3,high)==1 and h.dead)
print("OK: mortality, estate, archives, guild cleanup and combat fatalities")
