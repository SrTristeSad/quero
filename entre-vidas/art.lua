-- Original procedural portraits and pictograms. No external assets or RNG side effects.
local A={}
local skin={{.96,.79,.65},{.83,.61,.43},{.67,.43,.29},{.43,.26,.19},{.94,.72,.59}}
local hair={{.19,.15,.13},{.32,.20,.14},{.65,.44,.24},{.15,.17,.20},{.48,.27,.19}}
local shirts={{.19,.43,.44},{.39,.43,.64},{.68,.39,.39},{.46,.55,.33},{.42,.35,.53}}
local backgrounds={{.91,.94,.91},{.94,.89,.85},{.89,.91,.96},{.95,.91,.94},{.89,.94,.96}}
local function hash(s)
 local h=17
 for i=1,#s do h=(h*131+s:byte(i))%2147483647 end
 return h
end
function A.describe(name,id)
 local h=hash(tostring(name)..":"..tostring(id or 0))
 return {skin=h%5+1,hair=math.floor(h/5)%5+1,shirt=math.floor(h/25)%5+1,bg=math.floor(h/125)%5+1,style=math.floor(h/625)%4+1,glasses=math.floor(h/2500)%5==0}
end
local function color(c) love.graphics.setColor(c) end
local function ellipse(c,x,y,rx,ry) color(c);love.graphics.ellipse("fill",x,y,rx,ry) end
local function rect(c,x,y,w,h,r) color(c);love.graphics.rectangle("fill",x,y,w,h,r or 0,r or 0) end
local function line(c,...)
 color(c);love.graphics.line(...)
end
function A.portrait(name,id,age,x,y,size,alive)
 local g=love.graphics
 local p=A.describe(name,id)
 local k=skin[p.skin];local hc=hair[p.hair]
 if age and age>=65 then hc={.65,.65,.64} end
 g.push("all");g.translate(x,y);g.scale(size/100)
 rect(backgrounds[p.bg],0,0,100,100,12)
 if p.style==2 or p.style==4 then ellipse(hc,50,46,30,37) end
 ellipse(shirts[p.shirt],50,84,37,15)
 rect(k,43,60,14,16,5)
 ellipse(k,25,46,5,9);ellipse(k,75,46,5,9)
 ellipse(k,50,43,24,30)
 if p.style==1 then ellipse(hc,50,22,26,15);ellipse(hc,30,32,7,14)
 elseif p.style==2 then ellipse(hc,45,20,23,14);ellipse(hc,70,31,8,19)
 elseif p.style==3 then
  for i=0,5 do ellipse(hc,30+i*8,21+(i%2)*3,9,11) end
 else ellipse(hc,48,20,27,15);ellipse(hc,27,32,7,18);ellipse(hc,74,31,7,16) end
 local ink={.19,.15,.15}
 ellipse(ink,40,44,2.2,2.9);ellipse(ink,60,44,2.2,2.9)
 g.setLineWidth(1.4);line({.48,.29,.23},49,45,47,53,51,53)
 line({.45,.23,.24},45,61,50,63,55,61)
 if p.glasses then
  color(ink);g.rectangle("line",32,38,16,13,3,3);g.rectangle("line",52,38,16,13,3,3);g.line(48,42,52,42)
 end
 if alive==false then rect({.15,.18,.20,.44},0,0,100,100,12) end
 g.pop()
end
local icons={
 home={{2,12,12,3,22,12},{5,10,5,21,19,21,19,10},{10,21,10,14,14,14,14,21}},
 people={{3,21,3,18,6,15,12,15,15,18,15,21},{15,15,19,15,22,18,22,21}},
 social={{3,4,21,4,21,17,10,17,5,21,5,17,3,17,3,4},{7,9,17,9},{7,13,14,13}},
 economy={{3,7,21,7,21,21,3,21,3,7},{8,7,8,3,16,3,16,7},{3,12,21,12}},
 city={{3,21,3,8,10,8,10,21},{10,21,10,3,20,3,20,21},{1,21,23,21},{13,7,17,7},{13,12,17,12}},
 family={{12,5,12,12,5,12,5,19},{12,12,19,12,19,19},{9,5,15,5}},
 health={{9,3,15,3,15,9,21,9,21,15,15,15,15,21,9,21,9,15,3,15,3,9,9,9,9,3}},
 profile={{4,21,4,18,8,15,16,15,20,18,20,21,4,21}},
 calendar={{3,5,21,5,21,21,3,21,3,5},{3,10,21,10},{7,2,7,7},{17,2,17,7}},
 heart={{12,21,3,12,3,7,6,4,10,4,12,7,14,4,18,4,21,7,21,12,12,21}},
 rumor={{3,6,15,6,15,16,8,16,4,20,4,16,3,16,3,6},{17,10,21,10,21,21,17,18}},
 note={{5,3,19,3,19,21,5,21,5,3},{8,8,16,8},{8,12,16,12},{8,16,13,16}}
}
function A.icon(kind,x,y,size,tint)
 local g=love.graphics
 local paths=icons[kind] or icons.note
 g.push("all");g.translate(x,y);g.scale(size/24)
 color(tint or {.15,.35,.36});g.setLineWidth(1.7);g.setLineJoin("round")
 for _,path in ipairs(paths) do g.line(path) end
 if kind=="people" then g.circle("line",9,8,4);g.circle("line",18,9,3)
 elseif kind=="profile" then g.circle("line",12,8,5)
 elseif kind=="family" then g.circle("line",12,3,2);g.circle("line",5,21,2);g.circle("line",19,21,2) end
 g.pop()
end
function A.eventIcon(kind)
 if kind=="dinner" or kind=="invitation" then return "heart" end
 if kind=="reconcile" then return "social" end
 return "people"
end
return A
