-- Fictional RPG attributes and health. Values are game mechanics, not clinical advice.
local H={}
local E=require("economy")
local function clamp(x) return math.max(0,math.min(100,x)) end
function H.init(actor)
 actor.vitals={health=90,fitness=45,mood=70,intellect=50,charisma=50,illness=0,alive=true,deathWeek=0}
end
function H.ensure(s)
 if s.vitals==nil then H.init(s) end
 for _,n in ipairs(s.people) do if n.vitals==nil then H.init(n) end end
end
function H.act(s,id,log)
 if id~="rest" and id~="exercise" and id~="read" and id~="doctor" then return nil end
 if s.energy<=0 then return false,"Avance a semana." end
 local v=s.vitals
 if id=="doctor" then
  if s.money<120 then return false,"Consulta custa R$ 120." end
  if v.health==100 and v.illness==0 then return false,"Sua saúde está ótima." end
  E.charge(s,"Consulta médica",120);v.health=clamp(v.health+18);v.illness=0;log(s,"Você recebeu atendimento médico.")
 elseif id=="rest" then
  v.health=clamp(v.health+5);v.mood=clamp(v.mood+12);log(s,"Você reservou tempo para descansar.")
 elseif id=="exercise" then
  if v.illness>0 then return false,"Descanse enquanto estiver doente." end
  v.fitness=clamp(v.fitness+5);v.health=clamp(v.health+3);v.mood=clamp(v.mood+3);log(s,"Você se exercitou.")
 else
  v.intellect=clamp(v.intellect+5);v.mood=clamp(v.mood+2);log(s,"Você estudou por conta própria.")
 end
 s.energy=s.energy-1;return true
end
function H.tick(a,week,log,isPlayer)
 local v=a.vitals
 if not v.alive then return false end
 local label=isPlayer and "Você" or a.name
 local baseline=math.max(35,90-math.max(0,a.age-60)*2)
 if a.age>=65 and week%8==0 then v.fitness=clamp(v.fitness-1) end
 if v.health>baseline and a.age>=65 and week%4==0 then v.health=clamp(v.health-1) end
 if v.health==0 then
  -- No passive recovery from a fatal condition.
 elseif v.illness>0 then
  v.illness=v.illness-1;v.health=clamp(v.health+4)
  if v.illness==0 then log(label.." se recuperou da doença.") end
 elseif math.random()<.015 then
  v.illness=2;v.health=clamp(v.health-8);log(label.." adoeceu.")
 elseif v.health<baseline then v.health=math.min(baseline,v.health+1) end
 if a.age>=110 or v.health==0 or (a.age>=85 and math.random()<.003) then
  v.alive=false;v.deathWeek=week;v.health=0
  log(label.." faleceu aos "..a.age.." anos.");return true
 end
 return false
end
return H
