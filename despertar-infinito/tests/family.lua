local F=require("src.family")
local P=require("src.progression")
local S=require("src.social")
local R=require("src.romance")
local function low(a,b) return a end
local a,b=P.new("A"),P.new("B")
S.init(a,1,low);S.init(b,2,low)
R.init(a,"Masculino","Todos");R.init(b,"Feminino","Todos")
a.cityId=1;b.cityId=1;a.money=1000
a.partnerId=2;b.partnerId=1;a.romanticStatus="Casado";b.romanticStatus="Casado"
a.affinity="Fogo";a.talentFactor=1.35
for _,pair in ipairs({{a,b},{b,a}}) do local rel=S.relation(pair[1],pair[2]);rel.affinity=80;rel.trust=80 end
local f=F.new(3)
assert(F.plan(f,a,b,"birth",1,low))
assert(not F.plan(f,a,b,"birth",2,low))
assert(#f.minors==0)
F.tick(f,{a,b},9,low);assert(#f.minors==0)
F.tick(f,{a,b},10,low)
local c=f.minors[1]
assert(c.age==0 and c.genetics.affinity=="Fogo" and c.genetics.factor==1.35)
assert(c.level==0 and not c.awakened and F.cost(f,a)==15)
assert(not P.act(c,"work") and not P.awaken(c,low))
assert(F.related(a,c))
local grown
for month=11,226 do grown=F.tick(f,{a,b},month,low) end
assert(#grown==1 and grown[1]==c and c.age==18 and c.education==144)
assert(P.awaken(c,low) and c.talentFactor==1.35 and c.affinity=="Fogo")
assert(P.act(c,"wait") and c.age==18)
assert(not R.likes(a,c))
assert(F.plan(f,a,b,"adoption",227,low))
F.tick(f,{a,b,c},230,low)
local d=f.minors[1]
assert(d.origin=="adoption" and d.age==3 and d.socialId~=c.socialId)
assert(F.related(c,d))
print("OK: family, inheritance, age gates, adulthood and adoption")
