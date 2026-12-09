-- Procedural vector portraits, without external assets or generated textures.
local M={}
local skins={{.96,.80,.68},{.88,.68,.50},{.76,.53,.37},{.62,.40,.27},{.43,.27,.19},{.31,.20,.15}}
local hairs={{.15,.11,.09},{.32,.19,.10},{.63,.40,.17},{.13,.13,.16},{.72,.72,.74},{.54,.22,.13}}
local shirts={{.23,.43,.67},{.34,.60,.48},{.68,.34,.37},{.54,.38,.69},{.82,.58,.24},{.30,.33,.40}}
function M.draw(person,x,y,size)
 local g=love.graphics; local a=person.appearance or {skin=1,hair=1,style=1,shirt=1}
 local skin=skins[a.skin] or skins[1]; local hair=hairs[a.hair] or hairs[1]
 g.push('all'); g.translate(x,y); g.scale(size/100)
 g.setColor(.89,.92,.96); g.rectangle('fill',0,0,100,100,15,15)
 g.setColor(shirts[a.shirt] or shirts[1]); g.ellipse('fill',50,100,37,28)
 g.setColor(skin); g.rectangle('fill',42,62,16,20,5,5)
 g.setColor(hair); if a.style==3 then g.ellipse('fill',50,42,31,36) end
 g.setColor(skin); g.ellipse('fill',50,43,25,31); g.circle('fill',25,47,5); g.circle('fill',75,47,5)
 g.setColor(hair)
 if a.style==1 then g.ellipse('fill',50,22,26,15)
 elseif a.style==2 then g.ellipse('fill',48,20,28,14); g.polygon('fill',24,22,56,8,42,34,24,37)
 elseif a.style==3 then g.ellipse('fill',50,19,27,13)
 elseif a.style==4 then for i=0,4 do g.circle('fill',28+i*11,19+(i%2)*3,11) end
 else g.ellipse('fill',50,18,22,7) end
 g.setColor(.12,.13,.15); g.circle('fill',40,43,2.5); g.circle('fill',60,43,2.5)
 g.setColor(.48,.24,.22); g.setLineWidth(2); g.line(45,59,50,61,55,59)
 if person.alive==false then g.setColor(.18,.20,.24,.32); g.rectangle('fill',0,0,100,100,15,15) end
 g.pop()
end
return M
