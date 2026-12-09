local L=require("src.life")
local C=require("src.catalog")
local a=L.new(17,{model="female",age=30})
local b=L.new(29,{model="male",age=32})
local x=L.new(17,{model="female",age=30})
for k,v in pairs(a.genes) do assert(x.genes[k]==v) end
a.style.dye=4;a.style.weight=1
local child=L.child(a,b,123,"female")
assert(child.age==0 and child.style.dye==0 and child.style.weight==0)
for k,v in pairs(child.genes) do
 if k=="skin" then assert(v>=math.min(a.genes[k],b.genes[k]) and v<=math.max(a.genes[k],b.genes[k]))
 else assert(v==a.genes[k] or v==b.genes[k]) end
end
for seed=1,100 do
 for _,model in ipairs({"male","female"}) do
  local p=L.new(seed,{model=model,age=0})
  local saved=L.snapshot(p)
  for _,age in ipairs({0,1,3,12,13,17,18,64,65,120}) do
   L.setAge(p,age)
   local look=L.appearance(p)
   assert(C.parts.body[look.selected.body].stage==look.stage)
   for k,i in pairs(look.selected) do assert(i==0 or C.parts[k][i]) end
   for k,v in pairs(saved.genes) do assert(p.genes[k]==v) end
  end
  assert(L.restore(saved).age==0)
 end
end
local p=L.new(5,{age=25})
L.setOutfit(p,"adult",{top=2,bottom=3,shoes=1})
assert(L.appearance(p).selected.top==2)
L.setAge(p,7);assert(L.appearance(p).selected.top==0)
L.setAge(p,25);assert(L.appearance(p).selected.bottom==3)
assert(not L.restore({}))
print("Life generation, inheritance and aging tests passed")
