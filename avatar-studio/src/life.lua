-- Deterministic life-simulation character data. No LÖVE or graphics dependency.
local C=require("src.catalog")
local Expressions=require("src.expressions")
local L={version=1}
local M=2147483647
local function integer(v,lo,hi) return type(v)=="number" and v==v and v%1==0 and v>=lo and v<=hi end
local function rng(seed)
 assert(integer(seed,1,M-1),"seed must be an integer in 1..2147483646")
 local state=seed
 return function(n)
  state=(state*48271)%M
  return state%n+1
 end
end
local function copy(t)
 if type(t)~="table" then return t end
 local out={}
 for k,v in pairs(t) do out[k]=copy(v) end
 return out
end
local skin={{.97,.80,.67},{.86,.61,.43},{.69,.44,.28},{.47,.28,.17},{.29,.17,.11}}
local hair={{.14,.10,.08},{.28,.16,.10},{.48,.28,.13},{.76,.55,.29},{.64,.25,.12}}
local hairGray={.72,.71,.68}
local bounds={skin=5,hair=5,eyes=16,nose=10,mouth=20,build=3}
local geneKeys={"skin","hair","eyes","nose","mouth","build"}
local function genes(random)
 local out={}
 for _,k in ipairs(geneKeys) do out[k]=random(bounds[k]) end
 return out
end
function L.stage(age)
 assert(integer(age,0,120),"age must be 0..120")
 if age<3 then return "baby" elseif age<13 then return "child" elseif age<18 then return "teen" elseif age<65 then return "adult" end
 return "senior"
end
local function valid(p)
 if type(p)~="table" or p.version~=L.version or not integer(p.seed,1,M-1) or not integer(p.age,0,120) or (p.model~="female" and p.model~="male") then return false end
 if type(p.genes)~="table" or type(p.style)~="table" then return false end
 for _,k in ipairs(geneKeys) do if not integer(p.genes[k],1,bounds[k]) then return false end end
 local s=p.style
 if not integer(s.hair,0,#C.parts.hair) or not integer(s.dye,0,#hair) or not integer(s.weight,-1,1) or type(s.pregnant)~="boolean" then return false end
 if type(s.outfits)~="table" then return false end
 for _,stage in ipairs({"baby","child","teen","adult","senior"}) do
  local o=s.outfits[stage]
  if o~=nil then
   if type(o)~="table" then return false end
   for _,k in ipairs({"top","bottom","shoes","accessory"}) do
    if not integer(o[k],0,#C.parts[k]) then return false end
   end
  end
 end
 return true
end
L.validate=valid
function L.new(seed,options)
 options=options or {}
 local random=rng(seed)
 local model=options.model or (random(2)==1 and "female" or "male")
 local age=options.age==nil and 18+random(42) or options.age
 local p={version=L.version,seed=seed,age=age,model=model,genes=genes(random),
  style={hair=random(#C.parts.hair),dye=0,weight=0,pregnant=false,outfits={}}}
 assert(valid(p),"invalid character options")
 return p
end
function L.child(parentA,parentB,seed,model)
 assert(valid(parentA) and valid(parentB),"invalid parent")
 local p=L.new(seed,{age=0,model=model})
 local random=rng(seed)
 for _,k in ipairs(geneKeys) do
  local a,b=parentA.genes[k],parentB.genes[k]
  -- Simplified visual inheritance: categorical traits come from a parent;
  -- skin can take an intermediate palette value. No claim of biological accuracy.
  if k=="skin" then p.genes[k]=math.min(a,b)+random(math.abs(a-b)+1)-1
  else p.genes[k]=random(2)==1 and a or b end
 end
 return p
end
function L.setAge(p,age)
 assert(valid(p),"invalid character");L.stage(age)
 p.age=age
 if age<18 or age>=65 then p.style.pregnant=false end
 return p
end
function L.setWeight(p,weight)
 assert(valid(p) and integer(weight,-1,1),"invalid weight")
 p.style.weight=weight;return p
end
function L.setHair(p,index)
 assert(valid(p) and integer(index,0,#C.parts.hair),"invalid hairstyle")
 p.style.hair=index;return p
end
function L.setDye(p,index)
 assert(valid(p) and integer(index,0,#hair),"invalid dye")
 p.style.dye=index;return p
end
function L.setPregnant(p,value)
 assert(valid(p) and type(value)=="boolean","invalid pregnancy state")
 assert(not value or (p.model=="female" and L.stage(p.age)=="adult"),"unsupported pregnancy model")
 p.style.pregnant=value;return p
end
function L.setOutfit(p,stage,outfit)
 assert(valid(p),"invalid character")
 assert(stage=="baby" or stage=="child" or stage=="teen" or stage=="adult" or stage=="senior","invalid stage")
 -- Current pack lacks dedicated fitted infant/child garments.
 assert(stage=="adult" or stage=="senior" or stage=="teen","no fitted clothing for this stage")
 local o={}
 for _,k in ipairs({"top","bottom","shoes","accessory"}) do
  o[k]=outfit[k] or 0
  assert(integer(o[k],0,#C.parts[k]),"invalid outfit part")
 end
 p.style.outfits[stage]=o
 return p
end
local function body(p,stage)
 local f=p.model=="female"
 if stage=="baby" then return p.age==0 and 7 or 8 end
 if stage=="child" then return f and 10 or 9 end
 if stage=="teen" then return f and 12 or 11 end
 if stage=="senior" then return f and 15 or 14 end
 if f and p.style.pregnant then return 13 end
 local b=math.max(1,math.min(3,p.genes.build+p.style.weight))
 -- Index order: compact/athletic/curvy or slim/relaxed/robust.
 return (f and {2,3,1} or {4,6,5})[b]
end
local function defaultOutfit(p,stage)
 if stage=="baby" or stage=="child" then return {top=0,bottom=0,shoes=0,accessory=0} end
 local random=rng(p.seed)
 local tops={2,4,8}
 local bottoms={1,2,3,4,5}
 return {top=tops[random(#tops)],bottom=bottoms[random(#bottoms)],shoes=3,accessory=0}
end
function L.appearance(p,expression)
 assert(valid(p),"invalid character")
 local stage=L.stage(p.age)
 local g,s=p.genes,p.style
 local outfit=s.outfits[stage] or defaultOutfit(p,stage)
 local hairColor=s.dye>0 and hair[s.dye] or (stage=="senior" and hairGray or hair[g.hair])
 local eye,mouth=Expressions.resolve(p,stage,expression)
 local selected={body=body(p,stage),eyes=eye,nose=g.nose,mouth=mouth,
  hair=stage=="baby" and 0 or s.hair,top=outfit.top,bottom=outfit.bottom,shoes=outfit.shoes,accessory=outfit.accessory}
 local colors={body=copy(skin[g.skin]),hair=copy(hairColor)}
 if stage~="baby" and stage~="child" then
  local palette={{.31,.42,.61},{.64,.32,.35},{.25,.48,.39},{.72,.62,.42},{.23,.24,.28},{.75,.76,.78}}
  local random=rng(p.seed)
  random(7);random(7)
  colors.top=copy(palette[random(#palette)])
  colors.bottom=copy(palette[random(#palette)])
 end
 return {stage=stage,selected=selected,colors=colors,adjust={}}
end
-- Generate a reproducible population with independent seeds.
function L.population(seed,count,options)
 assert(integer(count,0,10000),"count must be 0..10000")
 local random=rng(seed)
 local out={}
 for i=1,count do out[i]=L.new(random(M-1),options) end
 return out
end
-- Serializable data only: the game can use its own JSON/save system.
function L.snapshot(p) assert(valid(p),"invalid character");return copy(p) end
function L.restore(data)
 if not valid(data) then return nil,"invalid life character" end
 return copy(data)
end
return L
