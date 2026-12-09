-- Renewable simulated residents, not a census of the entire fictional city.
local P=require("src.progression")
local S=require("src.social")
local R=require("src.romance")
local F=require("src.economy")
local City=require("src.cities")
local Family=require("src.family")
local M={targetPerCity=8,initialPerCity=6,arrivalLimit=2,softLimit=36}
local names={
 Masculino={"Rafael","Bruno","Lucas","Davi","Andre","Renan","Hugo","Vitor"},
 Feminino={"Sofia","Clara","Helena","Alice","Julia","Maya","Iris","Laura"},
 ["Nao binario"]={"Ariel","Noa","Alex","Sol","Kai","Robin","Luca","Sam"}
}
local surnames={"Costa","Lima","Rocha","Moura","Silva","Alves","Dias","Reis"}
function M.count(player,npcs,cityId)
 local n=0
 if player and not player.dead and player.cityId==cityId then n=n+1 end
 for _,p in ipairs(npcs) do if not p.dead and not p.fatalCause and p.cityId==cityId then n=n+1 end end
 return n
end
function M.create(families,cityId,rng)
 rng=rng or math.random
 local id=families.nextId;families.nextId=id+1
 local gender=R.genders[rng(1,#R.genders)]
 local list=names[gender]
 local name=list[rng(1,#list)].." "..surnames[rng(1,#surnames)].." #"..id
 local p=P.new(name,{civilian=true})
 p.baseAge=rng(18,60);p.age=p.baseAge;p.cityId=cityId
 p.money=rng(80,650)
 S.init(p,id,rng);R.init(p,gender,R.preferences[rng(1,#R.preferences)])
 Family.init(p);City.init(p);F.init(p)
 p.careerXP=rng(0,math.min(12,(p.age-18)*2))
 if rng(1,100)<=25 then P.awaken(p,rng);P.gain(p,rng(0,100));P.evaluate(p) end
 F.bestJob(p)
 p.origin="immigration"
 return p
end
function M.fill(families,player,npcs,cities,rng,initial)
 rng=rng or math.random
 local arrivals={}
 local limit=initial and M.softLimit or M.arrivalLimit
 local target=initial and M.initialPerCity or M.targetPerCity
 local total=#npcs+(player and not player.dead and 1 or 0)
 while #arrivals<limit and total<M.softLimit do
  local chosen,deficit
  for _,city in ipairs(cities.list) do
   local need=target-M.count(player,npcs,city.id)
   -- Severe damage discourages immigration, but never blocks basic replenishment.
   if not initial and city.condition<40 then need=math.min(need,2-M.count(player,npcs,city.id)) end
   if need>0 and (not deficit or need>deficit) then chosen,deficit=city,need end
  end
  if not chosen then break end
  local p=M.create(families,chosen.id,rng)
  npcs[#npcs+1]=p;arrivals[#arrivals+1]=p;total=total+1
 end
 return arrivals
end
function M.migrate(player,npcs,cities,rng)
 rng=rng or math.random
 local moved={}
 for _,p in ipairs(npcs) do
  if not p.dead and not p.fatalCause and not p.partnerId and #(p.childIds or {})==0 and not p.guildId and p.money>=City.travelFee+45 and rng(1,100)<=5 then
   local current=City.find(cities,p.cityId)
   local best,score=current,current and current.condition*current.activity/100 or 0
   for _,c in ipairs(cities.list) do
    local value=c.condition*c.activity/100
    if M.count(player,npcs,c.id)<M.targetPerCity and value>score+20 then best,score=c,value end
   end
   if best and best~=current then
    local from=p.cityId
    if City.travel(cities,p,best.id) then moved[#moved+1]={person=p,from=from,to=best.id} end
   end
  end
 end
 return moved
end
return M
