local P=require("src.progression")
local S=require("src.social")
local E=require("src.events")
local Save=require("src.save")
local function low(a,b) return a end
local function high(a,b) return b end
local p=P.new("A",{civilian=true});S.init(p,1,low);p.cityId=1;p.money=100
local n=P.new("B",{civilian=true});S.init(n,2,low);n.cityId=1
local city={id=1,condition=70}
local world={month=1,open={{cityId=1,rank="E"}}}
local state=E.new()
assert(not E.offer(state,p,{n},city,world,high))
local ev=assert(E.offer(state,p,{n},city,world,low));assert(ev.kind=="overtime")
assert(not E.offer(state,p,{n},city,world,low))
state=Save.decode(Save.encode(state))
assert(E.resolve(state,p,{n},city,1,low) and p.money==135 and p.careerXP==1)
assert(not E.resolve(state,p,{n},city,1,low))
world.month=2;assert(E.offer(state,p,{n},city,world,low).kind=="civil")
assert(E.resolve(state,p,{n},city,3,low))
S.relation(p,n).affinity=50
p.money=10
local function force(kind)
 for _,e in ipairs(E.candidates(p,{n},city,world)) do
  if e.kind==kind then e.playerId=p.socialId;e.cityId=1;e.month=world.month;state.pending=e;return end
 end
 error("Missing "..kind)
end
force("friend");assert(not E.resolve(state,p,{n},city,1,low) and state.pending and p.money==10)
p.money=100;assert(E.resolve(state,p,{n},city,1,low) and p.money==75 and n.money==25 and S.relation(n,p).trust==12)
force("rebuild");assert(E.resolve(state,p,{n},city,1,low) and city.condition==75)
p.businesses={[1]="shop"};force("business");assert(E.resolve(state,p,{n},city,1,low) and p.money==35)
p.dead=true;assert(not E.offer(state,p,{n},city,world,low))
assert(world.month==2)
print("OK: contextual events, cooldown, persistence, funds, transfers and consequences")
