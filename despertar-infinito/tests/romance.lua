local S=require("src.social")
local R=require("src.romance")
local function low(a,b) return a end
local function person(id,gender,pref)
 local p={name="P"..id,age=20,money=500,cityId=1}
 S.init(p,id,low);R.init(p,gender,pref);return p
end
local a,b,c=person(1,"Masculino","Todos"),person(2,"Feminino","Todos"),person(3,"Feminino","Nenhum")
for i=1,7 do assert(S.interact(a,b,"talk",i,low)) end
assert(R.interact(a,b,"flirt",8,low))
assert(not R.interact(a,b,"flirt",8,low))
assert(R.interact(a,b,"flirt",9,low))
assert(R.interact(a,b,"date",10,low))
assert(R.interact(a,b,"date",11,low))
assert(R.interact(a,b,"commit",12,low))
assert(a.partnerId==2 and b.partnerId==1)
assert(not R.interact(a,c,"flirt",13,low))
assert(R.interact(a,b,"marry",13,low) and R.status(a)=="Namorando")
for i=14,18 do assert(R.interact(a,b,"date",i,low)) end
assert(R.interact(a,b,"marry",19,low) and R.status(a)=="Casado" and R.status(b)=="Casado")
assert(R.interact(b,a,"breakup",20,low) and not a.partnerId and not b.partnerId)
local d=person(4,"Masculino","Todos");d.age=17
assert(not R.interact(a,d,"flirt",21,low))
assert(R.interact(a,c,"flirt",21,low) and R.attraction(c,a)==0)
local x,y=person(5,"Masculino","Todos"),person(6,"Masculino","Todos")
for i=1,7 do assert(S.interact(x,y,"talk",i,low)) end
for i=8,20 do R.tick({x,y},i,low) end
assert(x.partnerId==y.socialId and y.partnerId==x.socialId)
print("OK: preferences, reciprocal dating, marriage, rejection, breakup and NPC autonomy")
