-- Annual lifestyle simulation. Scores and illness probabilities are fictional game mechanics.
local base=require('career')
local M=setmetatable({},{__index=base})
local function clamp(x) return math.max(0,math.min(100,x)) end
local function log(s,msg)
 table.insert(s.log,1,{age=s.age,text=msg})
 if #s.log>70 then table.remove(s.log) end
end
M.routines={
 {key='nutrition',label='Alimentação',options={'Irregular','Regular','Equilibrada'},cost=600},
 {key='sleep',label='Sono',options={'Insuficiente','Regular','Adequado'},cost=0},
 {key='hygiene',label='Higiene',options={'Negligenciada','Regular','Cuidadosa'},cost=120},
 {key='leisure',label='Lazer',options={'Escasso','Regular','Frequente'},cost=300}
}
M.conditions={
 cold={label='Infecção passageira',cost=150,loss=5},
 injury={label='Lesão',cost=350,loss=7},
 chronic={label='Condição crônica',cost=600,loss=4}
}
local function init(s)
 if not s.wellness then
  s.wellness={nutrition=2,sleep=2,hygiene=2,leisure=2,energy=75,food=75,clean=75,mood=75,stress=20,conditions={},smoking=0,drinking=0,lastCost=0}
 end
 return s
end
function M.new() return init(base.new()) end
function M.decode(raw) local s=base.decode(raw); return s and init(s) or nil end
local function routine(key)
 for _,r in ipairs(M.routines) do if r.key==key then return r end end
end
local function fail(msg) return false,msg end
function M.annualCost(s)
 local w=s.wellness; local cost=0
 if s.age>=18 then for _,r in ipairs(M.routines) do if w[r.key]==3 then cost=cost+r.cost end end end
 return cost
end
function M.available(s,id,arg)
 local w=s.wellness
 if id=='routine' or id=='treat' or id=='habit' or id=='support' or id=='relax' then
  if not s.alive or s.actions<1 then return fail('É necessária uma ação disponível.') end
  if id=='routine' then
   if type(arg)~='table' or not routine(arg.key) or type(arg.level)~='number' or arg.level%1~=0 or arg.level<1 or arg.level>3 or w[arg.key]==arg.level then return fail('Escolha outra rotina válida.') end
  elseif id=='treat' then
   local d=M.conditions[arg]; local condition=w.conditions[arg]
   if not d or not condition or condition.controlled or s.money<d.cost then return fail('Condição indisponível, controlada ou saldo insuficiente.') end
  elseif id=='habit' then
   if s.age<18 or (arg~='smoking' and arg~='drinking') or w[arg]>0 then return fail('Somente adultos sem esse hábito.') end
  elseif id=='support' then
   if (arg~='smoking' and arg~='drinking') or w[arg]<=0 then return fail('Nenhum hábito a tratar.') end
  end
  return true
 end
 return base.available(s,id,arg)
end
function M.act(s,id,arg)
 local ok,why=M.available(s,id,arg); if not ok then return false,why end
 local w=s.wellness; local msg
 if id=='routine' then
  w[arg.key]=arg.level; msg='Rotina de '..routine(arg.key).label..': '..routine(arg.key).options[arg.level]..'.'
 elseif id=='treat' then
  local d=M.conditions[arg]; s.money=s.money-d.cost
  if arg=='chronic' then w.conditions[arg].controlled=true else w.conditions[arg]=nil end
  s.health=clamp(s.health+5); msg='Atendimento recebido: '..d.label..'.'
 elseif id=='habit' then
  w[arg]=20; msg='Um hábito prejudicial começou.'
 elseif id=='support' then
  w[arg]=math.max(0,w[arg]-35); msg=w[arg]==0 and 'Você abandonou o hábito prejudicial.' or 'Você buscou apoio para abandonar o hábito.'
 elseif id=='relax' then
  w.stress=clamp(w.stress-20); w.mood=clamp(w.mood+12); s.happy=clamp(s.happy+5); msg='Você reservou tempo para o lazer.'
 else
  local worked,result=base.act(s,id,arg)
  if worked then
   if id=='rest' then w.energy=clamp(w.energy+18); w.stress=clamp(w.stress-10)
   elseif id=='exercise' then w.stress=clamp(w.stress-5)
   elseif id=='work' or id=='side' then w.energy=clamp(w.energy-8); w.stress=clamp(w.stress+6)
   elseif id=='study' or id=='train' then w.energy=clamp(w.energy-4) end
  end
  return worked,result
 end
 s.actions=s.actions-1; log(s,msg); return true,msg
end
local function annualScore(value,level)
 return clamp(value+({-12,4,16})[level])
end
function M.advance(s)
 if not s.alive then return false,'Esta vida terminou.' end
 local w=s.wellness
 local cost=M.annualCost(s)
 local paid=math.min(cost,s.money); s.money=s.money-paid
 if paid<cost then s.economy.debt=s.economy.debt+cost-paid end
 w.lastCost=cost
 w.food=annualScore(w.food,w.nutrition)
 w.energy=annualScore(w.energy,w.sleep)
 w.clean=annualScore(w.clean,w.hygiene)
 w.mood=annualScore(w.mood,w.leisure)
 w.stress=clamp(w.stress+(s.job>0 and 8 or 2)+(w.energy<35 and 8 or 0)-(w.leisure==3 and 14 or w.leisure==2 and 6 or 0))
 local penalty=0
 for _,v in ipairs({w.food,w.energy,w.clean}) do if v<35 then penalty=penalty+4 end end
 for _,key in ipairs({'smoking','drinking'}) do
  if w[key]>0 then w[key]=clamp(w[key]+8); penalty=penalty+math.floor(w[key]/25) end
 end
 if not w.conditions.cold and math.random(100)<= (w.clean<35 and 20 or 4) then w.conditions.cold={years=0,controlled=false}; log(s,'Você desenvolveu uma infecção passageira.') end
 if not w.conditions.injury and math.random(100)<= (w.energy<35 and 12 or 2) then w.conditions.injury={years=0,controlled=false}; log(s,'Você sofreu uma lesão.') end
 if not w.conditions.chronic and s.age>=40 and math.random(100)<= (penalty>=8 and 8 or 2) then w.conditions.chronic={years=0,controlled=false}; log(s,'Uma condição crônica foi identificada.') end
 for key,d in pairs(M.conditions) do
  local c=w.conditions[key]
  if c then
   c.years=c.years+1
   penalty=penalty+(c.controlled and 0 or d.loss)
   if key~='chronic' and c.years>=2 then w.conditions[key]=nil; log(s,'Você se recuperou: '..d.label..'.') end
  end
 end
 s.health=clamp(s.health-penalty)
 s.happy=clamp(s.happy+(w.mood>=70 and 2 or w.mood<35 and -6 or 0)-(w.stress>=75 and 5 or 0))
 if s.job>0 and (w.energy<35 or w.stress>=75) then s.career.performance=clamp(s.career.performance-8) end
 local ok,msg=base.advance(s)
 if ok and (cost>0 or penalty>0) then log(s,'Rotina anual: R$ '..cost..' | impacto na saúde: -'..penalty..'.') end
 return ok,msg
end
function M.succeed(s,index)
 local ok,msg=base.succeed(s,index)
 if ok then s.wellness=nil; init(s) end
 return ok,msg
end
return M
