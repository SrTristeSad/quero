local sim=require("sim")
local s,selected,gender,orientation,notice=nil,1,"Homem",1,""
local buttons={}
local f
local function text(v,x,y,w)
 love.graphics.setColor(.12,.16,.21);love.graphics.printf(tostring(v),x,y,w or 450)
end
local function button(x,y,w,label,fn)
 love.graphics.setColor(.86,.90,.96);love.graphics.rectangle("fill",x,y,w,36,6,6)
 text(label,x+8,y+8,w-16)
 buttons[#buttons+1]={x=x,y=y,w=w,fn=fn}
end
function love.load()
 math.randomseed(os.time());f=love.graphics.newFont(15);love.graphics.setFont(f)
end
local function action(id)
 local ok,msg=sim.act(s,id,selected);notice=msg or ""
end
function love.draw()
 love.graphics.clear(.96,.96,.98);buttons={}
 local w,h=love.graphics.getDimensions()
 text("ENTRE VIDAS | Protótipo 0.2",24,20,500)
 if not s then
  text("Crie seu personagem adulto",24,70)
  button(24,110,240,"Gênero: "..gender,function() gender=gender=="Homem" and "Mulher" or "Homem" end)
  button(24,160,310,"Orientação: "..sim.orientations[orientation],function() orientation=orientation%#sim.orientations+1 end)
  button(24,215,240,"Começar aos 18 anos",function() s=sim.new(gender,sim.orientations[orientation]) end)
  return
 end
 text("Idade: "..s.age.." | Semana: "..s.week.." | R$ "..s.money.." | Ações: "..s.energy,24,58,w-48)
 text("Reputação: "..s.reputation.." | "..s.orientation,24,83,w-48)
 button(24,120,180,"Trabalhar",function() action("work") end)
 button(214,120,180,"Próxima semana",function() sim.advance(s);notice="" end)
 text("Pessoas",24,178)
 for i,n in ipairs(s.people) do local idx=i;button(24,208+(i-1)*46,200,n.name.." - "..n.relation,function() selected=idx end) end
 local n=s.people[selected]
 text(n.name.." | "..n.age.." anos",246,178,300)
 text("Confiança: "..n.trust.." | Atração: "..n.attraction,246,208,300)
 text(sim.status(s,selected),246,236,242)
 button(246,296,220,"Conversar",function() action("talk") end)
 button(246,342,220,"Flertar",function() action("flirt") end)
 button(246,388,220,"Convidar para encontro",function() action("date") end)
 button(246,434,220,"Encerrar romance",function() action("stop") end)
 button(246,480,220,"Propor relação aberta",function() action("open") end)
 text("Seus vínculos: "..sim.status(s,0),24,538,450)
 text(notice,24,610,450)
 local x=500; text("Diário",x,178,w-x-20)
 local y=208
 for _,entry in ipairs(s.log) do
  if y>h-70 then break end
  local _,lines=f:getWrap(entry,math.max(120,w-x-24));text(entry,x,y,math.max(120,w-x-24));y=y+#lines*18+10
 end
end
function love.mousepressed(x,y,b)
 if b~=1 then return end
 for _,r in ipairs(buttons) do if x>=r.x and x<=r.x+r.w and y>=r.y and y<=r.y+36 then r.fn();return end end
end
