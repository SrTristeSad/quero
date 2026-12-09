-- Headless procedural graphics tests; does not render real pixels.
local depth,draws=0,0
local function noop() end
local function shape(...) draws=draws+1 end
love={graphics={push=function() depth=depth+1 end,pop=function() depth=depth-1;assert(depth>=0) end,translate=noop,scale=noop,setColor=function(c) for _,v in ipairs(c) do assert(v>=0 and v<=1) end end,ellipse=shape,rectangle=shape,line=shape,circle=shape,setLineWidth=noop,setLineJoin=noop}}
local A=require('art')
math.randomseed(47);local expected=math.random();math.randomseed(47)
local variants={}
for i=1,120 do
 local name='Contato '..i
 local a,b=A.describe(name,i),A.describe(name,i)
 for k,v in pairs(a) do assert(v==b[k]) end
 assert(a.skin>=1 and a.skin<=5 and a.style>=1 and a.style<=4)
 local key=table.concat({a.skin,a.hair,a.shirt,a.bg,a.style,tostring(a.glasses)},':')
 variants[key]=true
 for _,age in ipairs({18,65,100}) do
  A.portrait(name,i,age,10,20,44,true);A.portrait(name,i,age,10,20,96,false)
  assert(depth==0)
 end
end
local count=0;for _ in pairs(variants) do count=count+1 end
assert(count>=100)
for _,k in ipairs({'home','people','social','economy','city','family','health','profile','calendar','heart','rumor','note','unknown'}) do A.icon(k,0,0,24);assert(depth==0) end
assert(A.eventIcon('dinner')=='heart' and A.eventIcon('reconcile')=='social')
assert(math.random()==expected)
print('OK: '..count..' variants, 720 portrait calls, 13 icons/fallbacks, '..draws..' draw calls, unchanged RNG')
