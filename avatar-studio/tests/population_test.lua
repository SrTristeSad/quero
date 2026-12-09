local L=require("src.life")
local E=require("src.expressions")
local C=require("src.catalog")
local K=require("src.avatar_cache")
local pop=L.population(123,100)
local same=L.population(123,100)
for i,p in ipairs(pop) do
 assert(p.seed==same[i].seed)
 local base=L.appearance(p)
 local genes=L.snapshot(p).genes
 for _,e in ipairs(E.names) do
  local v=L.appearance(p,e)
  assert(v.selected.body==base.selected.body and v.selected.nose==base.selected.nose)
  assert(C.parts.eyes[v.selected.eyes] and C.parts.mouth[v.selected.mouth])
  for k,g in pairs(genes) do assert(p.genes[k]==g) end
 end
 assert(K.key(base)==K.key(L.appearance(p)))
end
for _,kind in ipairs(C.order) do
 for _,p in ipairs(C.parts[kind]) do
  local x,y,w,h=(table.unpack or unpack)(p.rect)
  assert(x>=0 and y>=0 and x+w<=2688 and y+h<=1512)
 end
end
local p=L.new(3,{model="male",age=25})
assert(K.key(L.appearance(p))~=K.key(L.appearance(p,"angry")))
print("population and expression tests passed")
