local sim=require('sim')
local P=sim.people
-- Existing focused scenarios isolate other systems from narrative interruptions.
local function quietNew(...) local s=sim.new(...); if s then s.story.nextDay=1000000000 end; return s end
math.randomseed(42)
local s=quietNew(1)
assert(sim.act(s,'eat') and s.food==3)
assert(sim.act(s,'drink') and s.water==4)
assert(sim.act(s,'build') and s.shelter==2)
assert(sim.act(s,'sleep') and s.energy==100)
local n=P.meet(s); assert(n and s.pending==1)
n.trait='Reservado'; assert(not sim.choose(s,'invite'))
assert(sim.choose(s,'share') and s.pending==1 and n.trust==35)
assert(sim.choose(s,'invite') and n.status=='camp')
assert(sim.interact(s,n.id,'talk'))
n.trust=65; assert(sim.interact(s,n.id,'friend') and n.bond==1)
local copy=assert(sim.decode(sim.encode(s))); assert(copy.people[1].name==n.name and copy.people[1].bond==1)
assert(not sim.decode('broken'))
local v1='V1\nMecânico\n1\n8\n28\n100\n85\n85\n100\n75\n4\n5\n1\n3\n3\n1\n45\n1\n0\n0\n0\nTeste'
local old=assert(sim.decode(v1)); assert(old.people[1].name=='Lia' and old.people[1].status=='camp' and old.trust==45)
local camp=quietNew(1); local a=P.meet(camp); a.trait='Corajoso'; assert(sim.choose(camp,'invite'))
camp.food=0; camp.water=0; a.trust=10; camp.hour=23; assert(sim.act(camp,'sleep')); assert(a.status=='away')
local C=sim.character
local d=C.draft('Mecânico')
d.name='João'; d.age=42; d.identity=2
for i=1,5 do assert(C.allocate(d,'strength',1)) end
assert(not C.allocate(d,'strength',1) and not C.allocate(d,'agility',1))
local custom=assert(quietNew(1,d)); assert(custom.age==42 and custom.character.name=='João' and custom.character.attrs.strength==10)
assert(C.gain(custom.character,40) and custom.character.level==2 and custom.character.points==1)
assert(not sim.upgrade(custom,'strength')); assert(sim.upgrade(custom,'agility'))
local restored=assert(sim.decode(sim.encode(custom))); assert(restored.character.name=='João' and restored.character.level==2 and restored.character.attrs.agility==5)
assert(old.character.name=='Sobrevivente')
d.name='bad|name'; assert(not quietNew(1,d))
-- Relacionamentos, vontade própria e migração de NPCs.
local loveStory=quietNew(1)
local partner=P.meet(loveStory); partner.trait='Corajoso'; partner.interest=1
assert(sim.choose(loveStory,'invite'))
partner.trust=90; partner.bond=1; partner.affinity=0
assert(not sim.interact(loveStory,partner.id,'date'))
assert(sim.interact(loveStory,partner.id,'affection') and partner.affinity==12)
partner.affinity=100; partner.interest=0
assert(not sim.interact(loveStory,partner.id,'date'))
partner.interest=1
assert(sim.interact(loveStory,partner.id,'date') and partner.romance==1)
assert(not sim.interact(loveStory,partner.id,'marry'))
local snapshot=assert(sim.decode(sim.encode(loveStory)))
assert(P.activePartner(snapshot).id==partner.id and snapshot.people[1].affinity==100)
loveStory.day=loveStory.day+7; partner.trust=100
assert(sim.interact(loveStory,partner.id,'marry') and partner.romance==2)
assert(sim.interact(loveStory,partner.id,'breakup') and partner.romance==3 and not P.activePartner(loveStory))
local legacyNPC=assert(P.decode('1|Lia|28|Mecânico|Corajoso|65|100|4|4|camp|3|1'))
assert(legacyNPC.bond==1 and legacyNPC.romance==0 and legacyNPC.affinity==0)
local broken=quietNew(1); local b=P.meet(broken); b.trait='Corajoso'; assert(sim.choose(broken,'invite'))
b.bond=1; b.romance=1; b.since=1; b.trust=5; broken.food=0; broken.water=0; broken.hour=23
assert(sim.act(broken,'sleep') and b.romance==3 and not P.activePartner(broken))
-- Família: chegada, vagas, cuidados e persistência.
local F=sim.family
local home=quietNew(1)
local spouse=P.meet(home); spouse.trait='Corajoso'; assert(sim.choose(home,'invite'))
spouse.bond=1; spouse.romance=2; spouse.since=1; spouse.trust=100; spouse.affinity=100
home.day=10; home.trade=sim.trade.new(home.day); home.food=1000; home.water=1000
local random=math.random
math.random=function(a,b) if b then return a else return 1 end end
assert(sim.familyAction(home,'birth'))
math.random=random
assert(home.family.pending and home.family.pending.due==290 and F.occupied(home)==2)
assert(not sim.familyAction(home,'adopt'))
local other=P.meet(home); other.trait='Corajoso'; assert(not sim.choose(home,'invite')); assert(sim.choose(home,'leave'))
local restoredFamily=assert(sim.decode(sim.encode(home)))
assert(restoredFamily.family.pending.due==290)
for day=11,290 do home.day=day; F.daily(home,function() end) end
local kid=assert(home.family.children[1]); assert(kid.born==290 and kid.health==100 and not home.family.pending)
assert(not sim.familyAction(home,'teach',1))
home.day=290+5*365; home.trade=sim.trade.new(home.day); assert(sim.familyAction(home,'teach',1)); assert(kid.education==5)
assert(sim.familyAction(home,'bond',1)); assert(kid.bond==58)
kid.health=50; assert(sim.familyAction(home,'heal',1)); assert(kid.health==75)
local savedFamily=assert(sim.decode(sim.encode(home))); assert(savedFamily.family.children[1].education==5)
assert(#old.family.children==0)
-- Rotina: duração, reservas, recuperação, interrupções e persistência.
local routine=quietNew(1)
routine.food=500; routine.water=500
local result=assert(sim.fastForward(routine,30))
assert(result.hours==720 and routine.day==31 and routine.hour==8 and routine.health==100)
assert(result.food>0 and result.water>0 and routine.food==500-result.food and routine.water==500-result.water)
assert(sim.decode(sim.encode(routine)))
local year=quietNew(1); year.food=1000; year.water=1000
assert(sim.fastForward(year,365).hours==8760 and year.age==29)
local hungry=quietNew(1); hungry.food=0; hungry.hunger=60
local stop=assert(sim.fastForward(hungry,7)); assert(stop.hours==0 and hungry.day==1 and hungry.hour==8)
hungry.infected=1; assert(sim.fastForward(hungry,1).hours==0)
assert(not sim.fastForward(hungry,366))
local newborn=quietNew(1); local parent=P.meet(newborn); parent.trait='Corajoso'; assert(sim.choose(newborn,'invite'))
newborn.food=100; newborn.water=100; newborn.family.pending={parent=parent.id,due=2,mode='birth',health=100}
local arrival=assert(sim.fastForward(newborn,7))
assert(arrival.hours==15 and #newborn.family.children==1 and newborn.day==2)
-- Produção: custos, água, crescimento, sazonalidade e salvamento.
local base=quietNew(1)
base.materials=20; base.food=20; base.water=20
assert(sim.farmAction(base,'collector') and base.materials==16 and base.farm.collector==1)
assert(sim.farmAction(base,'garden') and base.materials==13 and base.food==18 and base.water==19)
assert(not sim.farmAction(base,'garden'))
local production=assert(sim.fastForward(base,8))
assert(production.hours==192 and base.farm.harvests==2)
assert(base.water>19 and base.food>=18)
local loaded=assert(sim.decode(sim.encode(base)))
assert(loaded.farm.harvests==2 and loaded.farm.garden==1 and loaded.farm.collector==1)
local dry=quietNew(1); dry.farm.garden=1; dry.water=0
sim.farm.daily(dry,function() end); assert(dry.farm.growth==0 and dry.water==0)
dry.day=100; dry.farm.collector=1
sim.farm.daily(dry,function() end); assert(dry.water==2 and dry.farm.growth==1)
assert(not sim.farm.decode('2|1|0|0',1))
assert(old.farm.garden==0)
-- Sucessão, preservação do mundo, parentesco e segunda geração.
local dynasty=quietNew(1); local parent2=P.meet(dynasty); parent2.trait='Corajoso'; assert(sim.choose(dynasty,'invite'))
dynasty.day=7000; dynasty.trade=sim.trade.new(dynasty.day); dynasty.food=500; dynasty.water=500; dynasty.farm.garden=1
local heir={id=1,name='Eva',born=1,health=80,bond=60,education=72,parent=parent2.id,mode='birth',generation=1,promoted=0,attrs={strength=4,agility=6,intellect=7,charisma=5,endurance=6}}
dynasty.family.children[1]=heir
parent2.romance=2; parent2.since=1; parent2.bond=1
assert(not sim.succeed(dynasty,1))
dynasty.dead=1; dynasty.health=0
assert(#sim.legacy.candidates(dynasty)==1)
local deadSave=assert(sim.decode(sim.encode(dynasty))); assert(deadSave.dead==1)
assert(sim.succeed(dynasty,1))
assert(dynasty.character.name=='Eva' and dynasty.age==19 and dynasty.skill==7)
assert(dynasty.day==7000 and dynasty.food==500 and dynasty.farm.garden==1)
assert(parent2.kin==1 and parent2.romance==0 and not P.activePartner(dynasty))
assert(not sim.interact(dynasty,parent2.id,'date'))
assert(sim.family.count(dynasty)==0 and #dynasty.legacy.history==1)
assert(sim.decode(sim.encode(dynasty)).legacy.current==1)
dynasty.age=94; dynasty.day=heir.born+95*365-1; dynasty.hour=23
assert(sim.act(dynasty,'sleep') and dynasty.dead==1 and heir.health==0)
assert(not sim.succeed(dynasty,1))
assert(old.legacy.current==0)
-- Escambo: agenda, preços marginais, conservação de recursos e migração.
local merchant=quietNew(1)
merchant.food=200; merchant.water=200; merchant.materials=200
assert(not sim.trade.active(merchant))
local waiting=assert(sim.fastForward(merchant,7,true))
assert(waiting.hours==40 and merchant.day==3 and sim.trade.active(merchant))
assert(merchant.trade.visits==1 and merchant.trade.untilDay==5)
local cost=assert(sim.trade.quote(merchant,'materials','medicine',1))
local beforeM,beforeMed=merchant.materials,merchant.medicine
local stockM,stockMed=merchant.trade.stock.materials,merchant.trade.stock.medicine
assert(sim.tradeAction(merchant,'materials','medicine',1))
assert(merchant.materials==beforeM-cost and merchant.medicine==beforeMed+1)
assert(merchant.trade.stock.materials==stockM+cost and merchant.trade.stock.medicine==stockMed-1)
assert(not sim.tradeAction(merchant,'food','food',1))
assert(not sim.tradeAction(merchant,'food','water',0))
local merchantCopy=assert(sim.decode(sim.encode(merchant)))
assert(merchantCopy.trade.deals==1 and merchantCopy.trade.stock.medicine==stockMed-1)
merchant.day=5; sim.trade.daily(merchant,function() end)
assert(not sim.trade.active(merchant) and merchant.trade.nextDay==11)
assert(old.trade.visits==0)
-- Comunidades: contato, ajuda, diplomacia e persistência.
local world=quietNew(1); world.food=500; world.water=500; world.materials=50
local fn=world.factions[1]
assert(not sim.factionAction(world,1,'aid'))
assert(sim.factionAction(world,1,'contact') and fn.known==1)
assert(not sim.factionAction(world,1,'aid'))
for i=1,5 do
    world.day=world.day+1; world.trade=sim.trade.new(world.day)
    assert(sim.factionAction(world,1,'aid'))
end
assert(fn.reputation==60 and fn.aid==5)
world.day=world.day+1; world.trade=sim.trade.new(world.day)
assert(sim.factionAction(world,1,'pact') and fn.pact==1)
local copyWorld=assert(sim.decode(sim.encode(world)))
assert(copyWorld.factions[1].pact==1 and copyWorld.factions[1].reputation==60)
world.day=14; local foodBefore=world.food
sim.factions.daily(world,function() end)
assert(world.food==foodBefore+2)
assert(sim.factionAction(world,1,'withdraw') and fn.pact==0 and fn.reputation==40)
local independent=quietNew(1); local pop=independent.factions[1].population
for day=2,365 do independent.day=day; sim.factions.daily(independent,function() end) end
assert(independent.factions[1].population>pop)
assert(independent.factions[2].leader>1 and independent.factions[2].known==0)
assert(old.factions[1].known==0)
-- Assentamento próprio: fundação, funções, expansão, ataque e salvamento.
local camp2=quietNew(1); camp2.food=500; camp2.water=500; camp2.materials=100
assert(not sim.settlementAction(camp2,'found'))
camp2.shelter=3
for i=1,2 do
    local n=P.meet(camp2); n.trait='Corajoso'; assert(sim.choose(camp2,'invite'))
end
assert(sim.settlementAction(camp2,'found') and camp2.settlement.founded==1)
assert(sim.settlementAction(camp2,'housing') and P.capacity(camp2)==6)
assert(sim.settlementAction(camp2,'assign',1,2))
assert(sim.settlementAction(camp2,'assign',2,6))
assert(sim.settlement.guard(camp2)==1)
local stock=camp2.food
assert(sim.settlement.work(camp2,camp2.people[1],function() end) and camp2.food>stock)
assert(sim.settlementAction(camp2,'policy',nil,2))
assert(sim.settlementAction(camp2,'defense'))
local savedCamp=assert(sim.decode(sim.encode(camp2)))
assert(savedCamp.settlement.housing==1 and sim.settlement.role(savedCamp,2)==6)
camp2.day=14; sim.settlement.daily(camp2,function() end)
assert(camp2.settlement.raids==1)
assert(old.settlement.founded==0)
-- Territórios: negociação, trégua, administração, rendimento e persistência.
local region=quietNew(1); region.food=500; region.water=500; region.materials=100
local R=sim.territory; local z=region.territory.regions[1]
assert(not sim.territoryAction(region,1,'mediate'))
region.factions[1].known=1; region.factions[2].known=1
region.factions[1].reputation=60; region.factions[2].reputation=60
z.tension=80
assert(sim.territoryAction(region,1,'mediate') and z.tension==40 and z.truce==15)
assert(not sim.territoryAction(region,1,'steward'))
region.day=2; region.trade=sim.trade.new(region.day); region.settlement.founded=1
region.factions[1].pact=1; region.factions[2].pact=1; z.tension=20
assert(sim.territoryAction(region,1,'steward') and z.owner==4)
local regionalSave=assert(sim.decode(sim.encode(region)))
assert(regionalSave.territory.regions[1].owner==4)
region.day=6; local yield=region.food; R.daily(region,function() end)
assert(region.food==yield+3)
assert(sim.territoryAction(region,1,'release') and z.owner==1)
z.owner=4; region.factions[2].pact=0; region.day=7
R.daily(region,function() end); assert(z.owner==1 and z.truce==21)
local dispute=quietNew(1); dispute.factions[1].known=1
dispute.day=6; dispute.territory.regions[1].tension=80
R.daily(dispute,function() end)
assert(dispute.territory.regions[1].disputes==1 and dispute.territory.events==1)
assert(old.territory.regions[1].owner==1)
-- Política: eleição, perda de cargo, recuperação, renúncia e persistência.
local pol=quietNew(1); pol.food=500; pol.water=500; pol.materials=100; pol.shelter=3
for i=1,2 do
    local n=P.meet(pol); n.trait='Corajoso'; assert(sim.choose(pol,'invite'))
end
assert(sim.settlementAction(pol,'found'))
assert(pol.politics.election==pol.day+30)
assert(sim.politicsAction(pol,'meeting') and pol.politics.approval==64)
assert(not sim.politicsAction(pol,'meeting'))
pol.politics.approval=0
sim.politics.elect(pol,function() end)
assert(not sim.politics.isLeader(pol) and pol.politics.votes==0)
assert(not sim.settlementAction(pol,'housing'))
assert(not sim.farmAction(pol,'collector'))
assert(not sim.politicsAction(pol,'law',2))
local polCopy=assert(sim.decode(sim.encode(pol)))
assert(polCopy.politics.leader==pol.politics.leader and polCopy.politics.elections==1)
pol.politics.approval=100
sim.politics.elect(pol,function() end)
assert(sim.politics.isLeader(pol) and pol.politics.votes==2)
assert(sim.politicsAction(pol,'law',2))
assert(sim.politicsAction(pol,'resign') and pol.politics.leader==sim.politics.COUNCIL)
assert(old.politics.election==0)
-- Pecuária: capacidade, compra, alimentação, reprodução e persistência.
local ranch=quietNew(1); ranch.food=500; ranch.water=500; ranch.materials=100
local A=sim.animals
assert(sim.animalAction(ranch,'pen'))
assert(not sim.animalAction(ranch,'buy',1))
ranch.day=3; sim.trade.daily(ranch,function() end)
assert(sim.animalAction(ranch,'buy',1))
assert(not sim.animalAction(ranch,'buy',1))
local hens=ranch.animals.herds[1]
assert(hens.female==1 and hens.male==1)
for i=1,7 do A.daily(ranch,function() end) end
assert(hens.young==2 and hens.output==7)
for i=1,14 do A.daily(ranch,function() end) end
assert(hens.female==2 and hens.male==2 and hens.young==0)
local ranchCopy=assert(sim.decode(sim.encode(ranch)))
assert(ranchCopy.animals.herds[1].female==2)
assert(sim.animalAction(ranch,'harvest',1) and hens.meat==3)
ranch.food=0; ranch.water=0
for i=1,5 do A.daily(ranch,function() end) end
assert(A.count(hens)==0 and ranch.animals.events==5)
assert(old.animals.pen==0)
-- Eventos: bloqueio, escolha inválida, efeito tardio e salvamento.
local storyState=sim.new(1); storyState.food=100; storyState.water=100
local E=sim.story
storyState.day=6; storyState.trade=sim.trade.new(6)
storyState.story.active=1
assert(not sim.act(storyState,'eat'))
assert(not sim.fastForward(storyState,1))
assert(not sim.storyAction(storyState,3))
assert(sim.decode(sim.encode(storyState)).story.active==1)
assert(sim.storyAction(storyState,1))
assert(storyState.food==98 and storyState.water==98 and storyState.story.due==11)
assert(not E.pending(storyState) and #storyState.story.history==1)
storyState.day=11; storyState.trade=sim.trade.new(11)
E.daily(storyState,function() end)
assert(storyState.food==101 and storyState.water==101 and storyState.story.due==0)
assert(#storyState.story.history==2 and storyState.story.history[2].id==6)
assert(sim.decode(sim.encode(storyState)).story.history[2].id==6)
local interrupted=sim.new(1); interrupted.food=100; interrupted.water=100
local stop=assert(sim.fastForward(interrupted,10))
assert(stop.hours==112 and E.pending(interrupted))
assert(old.story.active==0)
-- Equipamentos: combate abstrato, munição, desgaste, reparo e persistência.
local equipped=quietNew(1); local G=sim.gear; local q=equipped.gear
local silent=function() end
local low=function(a,b) return b and a or 1 end
local high=function(a,b) return b or a end
assert(not sim.gearAction(equipped,'equip',3))
q.condition[3]=80; q.ammo=2
assert(sim.gearAction(equipped,'equip',3))
local hit=G.encounter(equipped,silent,low)
assert(hit.damage==0 and q.ammo==1 and q.condition[3]==76 and q.wins==1)
local fail=G.encounter(equipped,silent,high)
assert(fail.damage>0 and q.ammo==0 and q.condition[4]<100)
G.encounter(equipped,silent,low); assert(q.ammo==0)
equipped.materials=10
assert(sim.gearAction(equipped,'repair',3) and q.condition[3]==100)
assert(sim.decode(sim.encode(equipped)).gear.weapon==3)
assert(sim.gearAction(equipped,'stance',1))
local durability=q.condition[3]
G.encounter(equipped,silent,low)
assert(q.condition[3]==durability)
assert(sim.gearAction(equipped,'stance',3))
q.ammo=1; G.encounter(equipped,silent,low)
assert(q.condition[3]==durability-7 and q.ammo==0)
assert(not G.decode('3|4|0|2|0|0|100|0|0|100|0'))
assert(old.gear.weapon==1)
-- Clima, exposição, higiene, tratamento e migração.
local climateState=quietNew(1); local CL=sim.climate
assert(CL.weather(1,12).season=='Primavera')
assert(CL.weather(300,1).season=='Inverno')
assert(CL.weather(17,12).rain==2)
climateState.day=300; climateState.hour=0; climateState.gear.armor=0
CL.tick(climateState,4,true,silent)
assert(climateState.climate.body<=355 and climateState.health<100)
CL.tick(climateState,8,false,silent); assert(climateState.climate.body>=365)
climateState.climate.hygiene=20; climateState.hour=23
CL.tick(climateState,1,false,silent); assert(climateState.climate.illness==48)
climateState.water=5; climateState.medicine=2
climateState.trade=sim.trade.new(climateState.day)
assert(sim.healthAction(climateState,'wash') and climateState.climate.hygiene>=99)
assert(sim.healthAction(climateState,'treat') and climateState.climate.illness<24)
assert(sim.decode(sim.encode(climateState)).climate.illness==climateState.climate.illness)
local clean=quietNew(1); clean.food=50; clean.water=50; clean.climate.hygiene=45
local washed=assert(sim.fastForward(clean,1)); assert(washed.washes==1 and clean.climate.hygiene>=90)
assert(not CL.decode('999|100|0|0'))
assert(old.climate.body==370)
-- Tecnologia: requisitos, pesquisa, energia, combustível e persistência.
local workshop=quietNew(1); local T=sim.tech; local q=workshop.tech
workshop.materials=100; workshop.shelter=5
assert(not sim.techAction(workshop,'research'))
assert(sim.techAction(workshop,'build') and q.level==1)
assert(not sim.techAction(workshop,'build'))
while q.research<3 do assert(T.action(workshop,'research',silent)) end
assert(T.action(workshop,'build',silent) and q.level==2)
q.fuel=2; T.daily(workshop,silent)
assert(q.energy==4 and q.fuel==1)
while q.research<4 do assert(T.action(workshop,'research',silent)) end
assert(T.action(workshop,'build',silent) and q.level==3)
local beforeWater=workshop.water
T.daily(workshop,silent)
assert(q.fuel==0 and q.energy==6 and workshop.water==beforeWater+3)
workshop.gear.condition[4]=20
assert(T.action(workshop,'coat',silent) and workshop.gear.condition[4]==80)
assert(T.action(workshop,'vest',silent) and q.energy==4 and q.crafted==2)
assert(sim.decode(sim.encode(workshop)).tech.level==3)
q.energy=0; T.daily(workshop,silent); assert(q.outages==1)
assert(not T.decode('6|0|0|0|1|0|0|0',workshop))
assert(old.tech.level==0)
-- Mercado: saque mínimo de comida e água para todas as profissões.
for origin=1,3 do
    local survivor=quietNew(origin)
    local food,water=survivor.food,survivor.water
    local rng=math.random
    math.random=function(a,b) return b and a or 1 end
    local ok,result=pcall(sim.act,survivor,'market')
    math.random=rng
    assert(ok and result)
    assert(survivor.food>=food+1 and survivor.water>=water+1)
    assert(survivor.hour==12 and survivor.dead==0)
    assert(sim.decode(sim.encode(survivor)))
end
-- Population: a lifetime archive must not block new survivors.
local renewed=quietNew(1)
for i=1,40 do
    local person=assert(P.meet(renewed)); assert(person.id==i)
    person.status='dead'; person.health=0
    renewed.pending=0; renewed.encounter=0
end
local visitor=assert(P.meet(renewed)); assert(visitor.id==41)
assert(P.living(renewed.people)==1 and #renewed.people==41)
visitor.trait='Corajoso'; assert(sim.choose(renewed,'invite'))
renewed.settlement.founded=1; renewed.shelter=3
renewed.politics.leader=41; sim.politics.start(renewed)
local extended=assert(sim.decode(sim.encode(renewed)))
assert(extended.politics.leader==41 and extended.people[1].status=='dead')
assert(sim.politics.leaderName(extended)==visitor.name)
local oldCouncil=assert(sim.politics.decode('41|60|31|0|0|0|0|0|1',renewed,true))
assert(oldCouncil.leader==sim.politics.COUNCIL)
assert(#P.list(extended.people,'dead')==40)
for seed=1,100 do
    math.randomseed(seed); local x=sim.new(seed%3+1)
    for i=1,100 do
        if x.dead==1 then break end
        if sim.story.pending(x) then assert(sim.storyAction(x,2))
        elseif x.pending==1 then
            if not sim.choose(x,'invite') then sim.choose(x,'leave') end
        else sim.act(x,sim.actions[math.random(#sim.actions)][1]) end
        assert(P.count(x)<=P.capacity(x))
        assert(x.hour>=0 and x.hour<24)
        for _,k in ipairs({'health','hunger','thirst','energy','morale','trust'}) do assert(x[k]>=0 and x[k]<=100) end
        for _,n in ipairs(x.people) do assert(n.trust>=0 and n.trust<=100 and n.health>=0 and n.health<=100) end
        assert(sim.decode(sim.encode(x)))
    end
end
print('PASS: NPCs, migration, persistence and 100 randomized simulations')
