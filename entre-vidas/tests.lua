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

-- New procedural contacts, family and marriage.
local family=sim.new("Mulher","Bissexual")
assert(sim.act(family,"meet") and #family.people==5 and family.people[5].age>=18)
local n=family.people[3];interested(n);n.marriageDesire=100;n.familyDesire=100
assert(sim.act(family,"flirt",3));assert(sim.act(family,"date",3))
local link=assert(sim.link(family,0,3))
family.week=link.since+8;family.energy=3;family.money=3000
link.quality=100;n.trust=100
assert(sim.act(family,"marry",3) and link.kind=="Casamento" and family.money==2500)
assert(sim.act(family,"family",3) and #family.plans==1 and family.money==1500)
assert(not sim.act(family,"family",3))
local due=family.plans[1].due
while family.week<due do sim.advance(family) end
assert(#family.children==1 and #family.plans==0)
assert(family.children[1].parents[2]==3 and sim.childAge(family,family.children[1])==0)
assert(#family.people==5 and family.money>=0)
assert(sim.act(family,"stop",3) and #family.children==1)
local cancelled=sim.new("Homem","Indefinida")
local q=cancelled.people[3];interested(q);q.familyDesire=100
assert(sim.act(cancelled,"flirt",3));assert(sim.act(cancelled,"date",3));cancelled.money=2000
assert(sim.act(cancelled,"family",3) and #cancelled.plans==1)
assert(sim.act(cancelled,"stop",3));sim.advance(cancelled)
assert(#cancelled.plans==0 and #cancelled.children==0 and cancelled.money==1800)
local cap=sim.new("Homem","Indefinida")
local used={}
while #cap.people<24 do cap.energy=3;assert(sim.act(cap,"meet")) end
assert(not sim.act(cap,"meet"))
for _,person in ipairs(cap.people) do assert(person.age>=18 and not used[person.name]);used[person.name]=true end
print("OK: procedural contacts, marriage, family, expenses and cancellation")

local save=require("save")
local career=sim.new("Mulher","Indefinida")
assert(not sim.act(career,"apply",2))
assert(sim.act(career,"apply",1))
assert(not sim.act(career,"work"))
sim.advance(career)
assert(career.money==720 and career.energy==2 and career.finance.xp==1)
assert(sim.act(career,"train") and career.money==620 and career.finance.xp==4)
assert(sim.act(career,"apply",2))
sim.advance(career)
assert(career.money==1000 and career.finance.xp==5)
assert(sim.act(career,"resign"))
career.money=50;sim.advance(career)
assert(career.money==0 and career.finance.debt==150 and career.energy==3)
assert(sim.act(career,"work"));assert(sim.act(career,"repay"))
assert(career.finance.debt==0 and career.money==100)
local files={}
local fs={read=function(path) return files[path] end,write=function(path,raw) files[path]=raw;return true end}
local ok,seq=save.write(fs,career,0);assert(ok and seq==1)
local restored,n=save.load(fs);assert(n==1 and restored.money==career.money and restored.people[1].name==career.people[1].name)
sim.advance(career);ok,seq=save.write(fs,career,seq);assert(ok and seq==2)
restored,n=save.load(fs);assert(n==2 and restored.week==career.week and restored.finance.debt==career.finance.debt)
files["life-b.sav"]="EV1:{broken"
restored,n=save.load(fs);assert(n==1 and restored.money==100)
assert(not save.unpack("return os.execute('bad')"))
assert(not save.unpack(save.pack({age=18},3)))
local before=files["life-a.sav"];fs.write=function() return false end
ok,seq=save.write(fs,career,1);assert(not ok and seq==1 and files["life-a.sav"]==before)
print("OK: career, income, debt, save round-trip, corruption recovery and failed writes")

-- Property, neighborhood and venues.
local town=sim.new("Homem","Indefinida")
assert(sim.livingCost(town)==200 and sim.assets(town)==0)
assert(not sim.act(town,"buyhome",1) and town.energy==3)
town.money=50000
assert(sim.act(town,"buyhome",1) and town.money==38000)
assert(sim.assets(town)==12000 and sim.livingCost(town)==135)
assert(not sim.act(town,"sellhome",1))
assert(sim.act(town,"move",2) and town.money==37900 and sim.livingCost(town)==320)
assert(sim.act(town,"sellhome",1) and town.money==48700 and sim.assets(town)==0)
assert(not sim.act(town,"visit",2))
sim.advance(town);assert(town.money==48380 and town.energy==3)
for _,person in ipairs(town.people) do person.life.routine=1 end
assert(sim.act(town,"visit",2) and town.money==48355 and #town.people==5)
assert(town.people[5].district=="Centro" and town.people[5].place==2 and town.city.visits==1)
assert(not sim.act(town,"visit",99))
local restoredTown=assert(save.unpack(save.pack(town,1)))
assert(restoredTown.city.home==2 and restoredTown.city.visits==1 and restoredTown.people[5].place==2)
local old=sim.new("Mulher","Bissexual");old.city=nil
for _,person in ipairs(old.people) do person.district=nil;person.place=nil;person.life=nil end
old.money=1234
local migrated=assert(save.unpack(save.pack(old,1)))
assert(migrated.money==1234 and migrated.city.home==1 and migrated.people[1].district=="Vila Nova")
town.city.home=99;assert(not save.unpack(save.pack(town,1)))
print("OK: property, housing, venues and 0.4 save migration")

-- Independent NPC finances, housing, recurring encounters and migration.
local nlife=require("npc_life")
local world=sim.new("Homem","Indefinida")
local person=world.people[1]
local f=person.life
f.job=1;f.xp=0;f.money=1000;f.debt=0;f.home=1;f.owned=false;f.routine=1
local beforePlayer=world.money
local random=math.random
math.random=function(a,b) if not a then return .99 end;if b then return a end;return 1 end
nlife.week(world,function() end)
math.random=random
assert(f.money==1220 and f.xp==1 and world.money==beforePlayer)
local count=#world.people
local prior=f.encounters
local ok,_,who=sim.act(world,"visit",1)
assert(ok and who==1 and #world.people==count and f.encounters==prior+1)
local _,_,second=sim.act(world,"visit",1)
assert(second==2 and #world.people==count)
f.money=14000;f.debt=0
math.random=function(a,b) if not a then return .99 end;if b then return a end;return 1 end
nlife.week(world,function() end)
math.random=random
assert(f.owned and f.money==2220 and sim.npcProperty(person)==12000)
local copy=assert(save.unpack(save.pack(world,7)))
assert(copy.people[1].life.owned and copy.people[1].life.money==2220)
local previous=sim.new("Mulher","Pansexual")
for _,n in ipairs(previous.people) do n.life=nil end
local migrated=assert(save.unpack(save.pack(previous,1)))
assert(migrated.people[1].life.job==1 and migrated.people[1].life.routine==1)
copy.people[1].life.routine=99;assert(not save.unpack(save.pack(copy,1)))
local capped=sim.new("Homem","Indefinida")
while #capped.people<24 do capped.energy=3;assert(sim.act(capped,"meet")) end
capped.energy=3;capped.people[1].life.routine=1
assert(sim.act(capped,"visit",1) and #capped.people==24)
print("OK: NPC finances, homes, repeat encounters, contact cap and 0.5 migration")

-- Health and succession: no passive revival, preserve world and distribute estate.
local health=require("health")
local legacy=require("legacy")
local wellness=sim.new("Mulher","Indefinida")
assert(sim.act(wellness,"exercise") and wellness.vitals.fitness==50)
assert(sim.act(wellness,"read") and wellness.vitals.intellect==55)
wellness.vitals.health=45;wellness.vitals.illness=2
assert(sim.act(wellness,"doctor") and wellness.vitals.health==63 and wellness.vitals.illness==0 and wellness.money==380)
local deadNPC=wellness.people[1]
deadNPC.vitals.health=0
assert(sim.advance(wellness) and not deadNPC.vitals.alive and not sim.link(wellness,1,2))
assert(not sim.act(wellness,"talk",1))
assert(save.unpack(save.pack(wellness,1)))
local dynasty=sim.new("Homem","Indefinida")
dynasty.week=1041;dynasty.age=38
dynasty.children={
 {id=1,name="Sofia",gender="Mulher",born=1,parents={0,3},care=95},
 {id=2,name="Lucas",gender="Homem",born=900,parents={0,3},care=80}
}
legacy.ensure(dynasty)
dynasty.money=10200;dynasty.city.owned[2]=true;dynasty.finance.debt=26000
assert(sim.act(dynasty,"will",1))
assert(not sim.act(dynasty,"inherit",1))
dynasty.vitals.health=0
assert(sim.advance(dynasty) and not dynasty.vitals.alive)
local net,shares=sim.estate(dynasty)
assert(net==20000 and shares[1]==15000 and shares[2]==5000)
assert(not sim.act(dynasty,"inherit",2))
local week=dynasty.week;local neighbor=dynasty.people[1]
assert(sim.act(dynasty,"inherit",1))
assert(dynasty.legacy.generation==2 and dynasty.legacy.name=="Sofia" and dynasty.age==20)
assert(dynasty.week==week and dynasty.money==15000 and dynasty.finance.debt==0)
assert(dynasty.people[1]==neighbor and #dynasty.children==0 and dynasty.legacy.kin[3])
assert(not sim.act(dynasty,"flirt",3) and sim.act(dynasty,"talk",3))
assert(not sim.act(dynasty,"inherit",1))
assert(dynasty.legacy.history[1].children[2].share==5000)
assert(save.unpack(save.pack(dynasty,2)))
local old=sim.new("Homem","Heterossexual");old.legacy=nil;old.vitals=nil
for _,n in ipairs(old.people) do n.vitals=nil end
local converted=assert(save.unpack(save.pack(old,3)))
assert(converted.legacy.generation==1 and converted.vitals.alive)
print("OK: health, succession, estate, kinship and migration")

-- Social memory, confirmed discovery, rumor propagation and invitations.
local social=require("social")
local neighborhood=sim.new("Homem","Indefinida")
local n=neighborhood.people[1]
assert(sim.act(neighborhood,"talk",1))
assert(n.social.memories[1].kind=="talk" and n.social.impression==1)
assert(sim.act(neighborhood,"talk",1) and #n.social.memories==1)
assert(#neighborhood.social.rumors==0)
social.publish(neighborhood,1)
assert(n.social.impression==-17 and #neighborhood.social.rumors==1)
neighborhood.people[1].trust=90
local rng=math.random
math.random=function(a,b) if not a then return 0 end;if b then return a end;return 1 end
social.week(neighborhood,function() end)
math.random=rng
assert(neighborhood.social.rumors[1].heard[2])
assert(neighborhood.people[2].social.memories[1].kind=="rumor")
assert(neighborhood.social.event)
neighborhood.energy=3
assert(sim.act(neighborhood,"apologize",1))
assert(n.social.impression==-13 and not sim.act(neighborhood,"apologize",1))
n.life.debt=75
local cash=neighborhood.money
assert(sim.act(neighborhood,"help",1) and n.life.debt==0 and neighborhood.money==cash-75)
assert(n.social.memories[1].kind=="help")
neighborhood.people[2].trust=65
neighborhood.social.event={host=2,cost=30,expires=neighborhood.week+2}
cash=neighborhood.money
assert(sim.act(neighborhood,"event_accept"))
assert(neighborhood.money==cash-30 and neighborhood.social.event==false)
assert(neighborhood.people[2].social.memories[1].kind=="party")
local copy=assert(save.unpack(save.pack(neighborhood,1)))
assert(copy.people[1].social.impression==n.social.impression and copy.social.rumors[1].heard[2])
copy.people[1].social.impression=101
assert(not save.unpack(save.pack(copy,1)))
local oldSocial=sim.new("Mulher","Indefinida");oldSocial.social=nil
for _,p in ipairs(oldSocial.people) do p.social=nil end
assert(save.unpack(save.pack(oldSocial,1)).social.nextId==1)
social.reset(neighborhood)
assert(#neighborhood.social.rumors==0 and #n.social.memories==0 and n.social.impression==0)
print("OK: social memory, rumors, help, apology, events and save migration")

-- Events 0.10: choices, adult eligibility, consent, reconciliation, costs and migration.
local events=require("events")
local scene=sim.new("Homem","Heterossexual")
local guest=scene.people[3]
interested(guest)
guest.trust=100;guest.attraction=100
scene.social.event={kind="invitation",host=3,cost=25,expires=scene.week+2}
local cash=scene.money
assert(sim.act(scene,"event_accept"))
assert(scene.money==cash-25 and scene.energy==2 and guest.interest)
assert(not sim.link(scene,0,3) and scene.social.event==false)
assert(sim.act(scene,"date",3) and sim.link(scene,0,3))
local bond=sim.link(scene,0,3)
bond.quality=45
scene.social.event={kind="reconcile",host=3,cost=0,expires=scene.week+2}
assert(sim.act(scene,"event_accept") and bond.quality==57)
scene.social.event={kind="dinner",host=3,cost=65,expires=scene.week+2}
cash=scene.money
assert(sim.act(scene,"event_decline") and scene.money==cash and scene.energy==0)
scene.energy=3
scene.legacy.kin[1]=true
interested(scene.people[1])
assert(not events.available(scene,1,"invitation"))
scene.social.event={kind="invitation",host=1,cost=25,expires=scene.week+2}
assert(not sim.act(scene,"event_accept") and scene.energy==3 and scene.money==cash)
assert(sim.act(scene,"event_decline"))
scene.people[1].trust=90
scene.people[2].district=scene.people[1].district
scene.social.event={kind="party",host=1,cost=45,expires=scene.week+2}
local trust=scene.people[2].trust
assert(sim.act(scene,"event_accept") and scene.people[2].trust==math.min(100,trust+2))
scene.social.event={host=1,cost=30,expires=scene.week+2}
assert(sim.eventSpec(scene.social.event).cost==30 and save.unpack(save.pack(scene,1)))
scene.social.event={kind="dinner",host=3,cost=65,expires=scene.week+2}
local restored=assert(save.unpack(save.pack(scene,2)))
assert(restored.social.event.kind=="dinner")
restored.social.event.cost=0;assert(not save.unpack(save.pack(restored,3)))
print("OK: event variety, consent, reconciliation, costs, family exclusion and migration")

-- Preferences: discovery, editable protagonist, compatibility and save migration.
local prefs=require("preferences")
local tastes=sim.new("Homem","Heterossexual")
local n=tastes.people[1]
assert(prefs.valid(tastes.preferences) and not n.preferences.known)
assert(sim.act(tastes,"hobby",2) and tastes.preferences.hobby=="Leitura")
assert(sim.act(tastes,"goal",3) and tastes.preferences.goal=="Casamento")
assert(sim.act(tastes,"style",1) and tastes.preferences.style=="Carinho")
assert(sim.act(tastes,"initiative",2) and tastes.preferences.initiative=="Tomar iniciativa")
assert(tastes.orientation=="Heterossexual" and tastes.energy==3)
assert(not sim.act(tastes,"hobby",99))
n.trust=39
assert(not sim.act(tastes,"discover",1) and tastes.energy==3)
n.trust=40
assert(sim.act(tastes,"discover",1) and n.preferences.known and tastes.energy==2)
assert(not sim.act(tastes,"discover",1) and tastes.energy==2)
n.preferences.hobby="Leitura";n.preferences.goal="Casamento";n.preferences.style="Carinho";n.preferences.initiative="Receber iniciativa"
assert(prefs.affinity(n,tastes)==12)
n.preferences.goal="Relação aberta"
assert(prefs.affinity(n,tastes)==5)
local noConflict=prefs.score(n,tastes,false)
assert(math.abs(noConflict-prefs.score(n,tastes,true)-n.loyalty*.35)<.00001)
local recovered=assert(save.unpack(save.pack(tastes,1)))
assert(recovered.preferences.hobby=="Leitura" and recovered.people[1].preferences.known)
recovered.people[1].preferences.hobby="invalid"
assert(not save.unpack(save.pack(recovered,2)))
tastes.preferences=nil;for _,p in ipairs(tastes.people) do p.preferences=nil end
local migrated=assert(save.unpack(save.pack(tastes,3)))
assert(prefs.valid(migrated.preferences) and prefs.valid(migrated.people[1].preferences))
print("OK: preferences, affinity, discovery and save migration")

-- Save I/O failures must not crash or discard the other slot.
local stable=sim.new("Homem","Indefinida")
local slots={}
local fs={
 read=function(path) return slots[path] end,
 write=function(path,data) slots[path]=data;return true end
}
local ok,seq=save.write(fs,stable,0);assert(ok and seq==1)
fs.read=function(path) if path=="life-b.sav" then error("read failed") end;return slots[path] end
local loaded,n=save.load(fs);assert(loaded and n==1)
fs.write=function() error("write failed") end
ok,seq=save.write(fs,stable,seq);assert(not ok and seq==1)
loaded,n=save.load(fs);assert(loaded and n==1)
-- Deceased contacts no longer have their trust or cooldown changed.
local frozen=sim.new("Mulher","Indefinida")
local deceased=frozen.people[1];deceased.vitals.health=0
assert(sim.advance(frozen))
local trust,cooldown=deceased.trust,deceased.cooldown
for i=1,10 do assert(sim.advance(frozen)) end
assert(not deceased.vitals.alive and deceased.trust==trust and deceased.cooldown==cooldown)
assert(save.unpack(save.pack(frozen,1)))
print("OK: save I/O errors and frozen historical contacts")
