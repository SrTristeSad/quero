local sim=require('sim')
local P=sim.people
math.randomseed(42)
local s=sim.new(1)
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
local camp=sim.new(1); local a=P.meet(camp); a.trait='Corajoso'; assert(sim.choose(camp,'invite'))
camp.food=0; camp.water=0; a.trust=10; camp.hour=23; assert(sim.act(camp,'sleep')); assert(a.status=='away')
local C=sim.character
local d=C.draft('Mecânico')
d.name='João'; d.age=42; d.identity=2
for i=1,5 do assert(C.allocate(d,'strength',1)) end
assert(not C.allocate(d,'strength',1) and not C.allocate(d,'agility',1))
local custom=assert(sim.new(1,d)); assert(custom.age==42 and custom.character.name=='João' and custom.character.attrs.strength==10)
assert(C.gain(custom.character,40) and custom.character.level==2 and custom.character.points==1)
assert(not sim.upgrade(custom,'strength')); assert(sim.upgrade(custom,'agility'))
local restored=assert(sim.decode(sim.encode(custom))); assert(restored.character.name=='João' and restored.character.level==2 and restored.character.attrs.agility==5)
assert(old.character.name=='Sobrevivente')
d.name='bad|name'; assert(not sim.new(1,d))
-- Relacionamentos, vontade própria e migração de NPCs.
local loveStory=sim.new(1)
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
local broken=sim.new(1); local b=P.meet(broken); b.trait='Corajoso'; assert(sim.choose(broken,'invite'))
b.bond=1; b.romance=1; b.since=1; b.trust=5; broken.food=0; broken.water=0; broken.hour=23
assert(sim.act(broken,'sleep') and b.romance==3 and not P.activePartner(broken))
for seed=1,100 do
    math.randomseed(seed); local x=sim.new(seed%3+1)
    for i=1,100 do
        if x.dead==1 then break end
        if x.pending==1 then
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
