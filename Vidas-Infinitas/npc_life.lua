-- NPC autonomy: separate annual ledger, career and location decisions.
local base=require('parenting')
local P=require('places')
local M=setmetatable({},{__index=base})
local function clamp(v) return math.max(0,math.min(100,v)) end
local function has(t,id) for _,v in ipairs(t or {}) do if v==id then return true end end return false end
local function log(s,msg)
 table.insert(s.log,1,{age=s.age,text=msg}); if #s.log>70 then table.remove(s.log) end
end
local function jobId(title)
 for i,j in ipairs(M.jobs) do if j.title==title then return i end end
 if title=='Comerciante' then return 2 end
 return 0
end
local function initNPC(n)
 if not n.autonomy then
  local skills={}
  for _,k in ipairs(M.skills) do skills[k.key]=math.min(100,math.floor((n.genes.intel+n.genes.charisma)/8)+n.edu*2) end
  n.autonomy={job=jobId(n.job),rank=1,tenure=0,yearsWorked=0,performance=55,skills=skills,debt=0,lastIncome=0,lastCost=0,happiness=65,history={},retired=n.job=='Aposentado(a)'}
  if n.alive and n.autonomy.job>0 then n.job=M.jobs[n.autonomy.job].title end
 end
 return n.autonomy
end
local function init(s)
 s.npcLifeEnabled=true
 for _,n in ipairs(s.npcs) do initNPC(n) end
 return s
end
function M.new() return init(base.new()) end
function M.decode(raw) local s=base.decode(raw); if s then return init(s) end end
function M.npcLife(s,i) local n=s.npcs[i]; return n and initNPC(n) end
local function note(s,n,msg,important)
 local a=n.autonomy
 table.insert(a.history,1,{age=n.age,year=s.social.year,text=msg})
 if #a.history>8 then table.remove(a.history) end
 if important and (n.bond>=55 or n.relation=='Filho(a)' or n.relation=='Irmão(ã)') then log(s,n.name..': '..msg) end
end
local function eligible(n,j)
 return n.age>=j.age and n.edu>=j.edu and n.genes.intel>=(j.intel or 0) and (not j.skill or n.autonomy.skills[j.skill]>=j.level)
end
local function salary(n)
 local a=n.autonomy; local j=M.jobs[a.job]
 if a.retired then return 18000 end
 if not j then return 0 end
 return P.salary(n,math.floor(j.pay*(100+25*(a.rank-1))/100))*12
end
local function minorChild(n,living)
 for _,c in ipairs(living) do if c.age<18 and has(c.parents,n.uid) then return true end end
 return false
end
local function annual(s,n,living)
 local a=initNPC(n)
 local goal=n.socialProfile.goal
 if n.age>=65 and not a.retired then
  a.retired=true; a.job=0; a.rank=1; a.tenure=0; n.job='Aposentado(a)'
  note(s,n,'Iniciou a aposentadoria.',true)
 elseif n.age>=14 and n.age<65 then
  -- Train without changing the inherited genes; interests determine specialization.
  local keys={'technology','communication','cooking','creative','business','science'}
  local preferred={Tecnologia='technology',Arte='creative',Música='creative',Culinária='cooking',Leitura='science',Jogos='technology'}
  local k=preferred[n.socialProfile.interests[1]] or keys[math.random(#keys)]
  a.skills[k]=clamp(a.skills[k]+(goal=='Aprendizado' and 6 or 3))
  if a.job==0 then
   local candidates={}
   for i,j in ipairs(M.jobs) do if eligible(n,j) then candidates[#candidates+1]=i end end
   if #candidates>0 and math.random(100)<=math.max(15,55+P.city(n).jobs+P.region(n).employment) then
    local id=candidates[math.random(#candidates)]
    if goal=='Carreira' then id=candidates[#candidates] end
    a.job=id; a.rank=1; a.tenure=0; a.performance=60; n.job=M.jobs[id].title
    note(s,n,'Conseguiu emprego como '..n.job..'.',true)
   end
  else
   a.performance=clamp(a.performance+math.random(-8,12)+(goal=='Carreira' and 3 or 0))
   if math.random(100)<=(a.performance<30 and 15 or 3)+math.max(0,-P.region(n).employment)/5 then
    a.job=0; a.rank=1; a.tenure=0; n.job='Sem emprego'; note(s,n,'Perdeu o emprego.',true)
   else
    a.tenure=a.tenure+1
    if a.rank<3 and a.tenure>=2*a.rank and a.performance>=75 then a.rank=a.rank+1; a.performance=60; note(s,n,'Recebeu uma promoção.',true) end
   end
  end
 end
 local income=salary(n)
 if a.job>0 then a.yearsWorked=a.yearsWorked+1 end
 local cost=n.age>=18 and P.expense(n,math.max(1200,math.floor(income*60/100))) or 0
 if n.age>=18 then
  local count=0; for _,c in ipairs(living) do if c.age<18 and has(c.parents,n.uid) then count=count+1 end end
  cost=cost+P.expense(n,count*600)
 end
 a.lastIncome=income; a.lastCost=cost
 local available=n.money+income; n.money=math.max(0,available-cost); a.debt=a.debt+math.max(0,cost-available)
 local repay=math.min(a.debt,math.floor(n.money/5)); n.money=n.money-repay; a.debt=a.debt-repay
 a.happiness=clamp(a.happiness+(a.debt>0 and -3 or 2))
 -- Only independent, unpartnered adults without minor dependents move alone.
 if n.age>=18 and n.age<65 and n.mate==0 and not minorChild(n,living) and math.random(100)<=(goal=='Carreira' and 12 or 4) then
  local current=n.location.city; local best
  for i,c in ipairs(P.cities) do
   if i~=current and c.country==P.city(n).country and n.money>=c.move+700 then
    local score=goal=='Patrimônio' and (200-c.cost) or c.salary
    local currentScore=goal=='Patrimônio' and (200-P.city(n).cost) or P.city(n).salary
    if score>currentScore and (not best or score>best.score) then best={id=i,score=score} end
   end
  end
  if best then
   n.money=n.money-P.cities[best.id].move-700
   n.location={city=best.id,district=2}
   a.job=0; a.rank=1; a.tenure=0; n.job='Sem emprego'
   note(s,n,'Mudou-se para '..P.cities[best.id].name..'.',true)
  end
 end
end
function M.act(s,id,arg) local ok,msg=base.act(s,id,arg); if ok then init(s) end; return ok,msg end
function M.advance(s)
 local ok,msg=base.advance(s); if not ok then return ok,msg end
 init(s)
 local living={}; for _,n in ipairs(s.npcs) do if n.alive then living[#living+1]=n end end
 for _,n in ipairs(living) do annual(s,n,living) end
 -- NPCs can initiate contact rather than only responding to player actions.
 if s.alive and #living>0 then
  for step=1,math.min(3,#living) do
   local n=living[math.random(#living)]
   if n.bond>=55 and math.random(100)<=18 then
    for i,v in ipairs(s.npcs) do if v==n then
     local r=base.relationship(s,i)
     n.bond=clamp(n.bond+3); r.affinity=n.bond; r.trust=clamp(r.trust+2); r.lastContact=s.social.year
     local msg='Procurou você para conversar.'
     table.insert(r.memories,1,{year=s.social.year,text=msg}); if #r.memories>8 then table.remove(r.memories) end
     note(s,n,msg,true); break
    end end
   end
  end
 end
 return true,msg
end
function M.succeed(s,i)
 local heir=s.npcs[i]; local a=heir and heir.autonomy
 local ok,msg=base.succeed(s,i)
 if not ok then return ok,msg end
 if a then
  s.career.skills=a.skills
  s.career.rank=a.rank; s.career.tenure=a.tenure; s.career.performance=a.performance
  s.economy.yearsWorked=a.yearsWorked; s.economy.debt=a.debt
  s.economy.retired=a.retired; s.job=a.retired and 0 or a.job
 end
 init(s); return true,msg
end
return M
