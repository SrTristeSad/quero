-- Temporary room illustrations and replaceable full-body renderer.
local M={}
local ok,provider=pcall(require,'avatar_provider')
if not ok or type(provider)~='table' or type(provider.draw)~='function' then provider=nil end
local ink={.22,.24,.28}
local function box(g,x,y,w,h,c,r)
 g.setColor(c); g.rectangle('fill',x,y,w,h,r or 0,r or 0)
 g.setColor(ink); g.setLineWidth(1.5); g.rectangle('line',x,y,w,h,r or 0,r or 0)
end
local function line(g,c,...)
 g.setColor(c); g.setLineWidth(1.5); g.line(...)
end
local function window(g)
 box(g,162,20,106,74,{.49,.76,.88},2)
 line(g,{.95,.95,.91},215,21,215,93); line(g,{.95,.95,.91},163,56,267,56)
 g.setColor(.95,.86,.55); g.circle('fill',245,36,10)
end
function M.room(v,house)
 local g=love.graphics
 g.push('all')
 local walls={{.67,.82,.78},{.82,.76,.86},{.88,.83,.67}}
 g.setColor(walls[v.room]); g.rectangle('fill',0,0,430,170)
 g.setColor(.76,.57,.40); g.rectangle('fill',0,170,430,90)
 for i=0,7 do line(g,{.60,.45,.34},215+(i-3.5)*25,170,i*65-15,260) end
 line(g,ink,0,170,430,170); window(g)
 if house then box(g,278,19,29,31,{.92,.86,.70},2); line(g,ink,282,41,291,31,302,40) end
 if v.room==1 then
  box(g,12,99,126,64,{.58,.39,.28},3); box(g,15,165,13,22,{.58,.39,.28}); box(g,122,165,13,22,{.58,.39,.28})
  box(g,26,77,48,28,{.33,.39,.47},2); box(g,31,82,38,18,{.75,.83,.87},1)
  box(g,92,86,28,13,{.91,.85,.66},2)
  box(g,286,102,126,88,{.46,.32,.26},4); box(g,292,110,114,70,{.55,.66,.85},4); box(g,294,112,32,30,{.94,.93,.87},5)
  line(g,ink,331,111,331,180)
 elseif v.room==2 then
  box(g,15,104,166,70,{.37,.55,.62},8); box(g,26,139,144,43,{.54,.71,.73},6); box(g,15,144,20,49,{.37,.55,.62},5); box(g,161,144,20,49,{.37,.55,.62},5)
  box(g,293,108,102,49,{.25,.28,.34},3); box(g,300,114,88,36,{.55,.69,.77},2)
  g.setColor(.67,.47,.47); g.ellipse('fill',330,205,82,30); g.setColor(ink); g.ellipse('line',330,205,82,30)
 else
  box(g,282,77,116,93,{.72,.54,.37},2); box(g,282,77,116,15,{.91,.87,.77},2)
  box(g,291,98,48,60,{.71,.73,.75},3); box(g,348,98,42,60,{.87,.84,.72},2)
  box(g,15,132,146,29,{.62,.42,.29},4); box(g,23,161,12,42,{.62,.42,.29}); box(g,141,161,12,42,{.62,.42,.29})
  g.setColor(.93,.92,.81); g.ellipse('fill',82,146,21,8)
 end
 g.pop()
end
-- Foot anchor (x,y); height in logical pixels; phase in radians; facing -1/+1.
function M.character(person,v)
 local g=love.graphics
 local h=person.age<13 and 86 or person.age<18 and 110 or 132
 g.push('all')
 g.setColor(.16,.18,.21,.23); g.ellipse('fill',v.x,v.y,20,5)
 if provider then
  provider.draw(person,v.x,v.y,h,v.pose,v.phase,v.facing)
 else
  -- Deliberately neutral placeholder, not the final avatar design.
  g.translate(v.x,v.y); g.scale(h/132,h/132)
  local step=v.pose=='walk' and math.sin(v.phase)*9 or 0
  local bounce=v.pose=='exercise' and math.abs(math.sin(v.phase))*9 or 0
  g.translate(0,-bounce)
  line(g,ink,-7,-44,-9+step,0); line(g,ink,7,-44,9-step,0)
  box(g,-15,-89,30,47,{.46,.54,.62},6)
  line(g,ink,-15,-80,-24-step,-48); line(g,ink,15,-80,24+step,-48)
  g.setColor(.76,.69,.62); g.circle('fill',0,-108,19)
  g.setColor(ink); g.circle('line',0,-108,19)
  if v.pose=='rest' then line(g,ink,-9,-109,-4,-109); line(g,ink,4,-109,9,-109)
  else g.circle('fill',-6,-110,1.8); g.circle('fill',6,-110,1.8) end
 end
 g.pop()
end
return M
