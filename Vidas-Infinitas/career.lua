-- Education and employment extension. No global state is modified.
local base=require('economy')
local core=require('sim')
local places=require('places')
local M=setmetatable({},{__index=base})
M.skills={
 {key='technology',label='Tecnologia',cost=350},
 {key='communication',label='Comunicação',cost=200},
 {key='cooking',label='Culinária',cost=180},
 {key='creative',label='Arte e design',cost=300},
 {key='business',label='Negócios',cost=400},
 {key='science',label='Ciências',cost=300}
}
M.schools={{label='Pública',cost=0},{label='Particular',cost=1800}}
M.colleges={{label='Pública',cost=0},{label='Particular',cost=2400}}
local function clamp(x) return math.min(100,math.max(0,x)) end
local function log(s,msg)
 table.insert(s.log,1,{age=s.age,text=msg})
 if #s.log>70 then table.remove(s.log) end
end
local function init(s)
 if not s.career then
  s.career={skills={},school=1,college=1,rank=1,tenure=0,performance=50,applications=0,rejections=0,certificates={}}
  for _,k in ipairs(M.skills) do s.career.skills[k.key]=math.floor((s.intel+s.charisma)/8) end
 end
 return s
end
function M.new() return init(base.new()) end
function M.decode(raw) local s=base.decode(raw); return s and init(s) or nil end
function M.monthlyPay(s) return core.monthlyPay(s) end
function M.stage(s)
 if s.edu<9 then return 'Ensino fundamental' elseif s.edu<12 then return 'Ensino médio' elseif s.edu<16 then return 'Ensino superior' else return 'Graduação concluída' end
end
local function skillBy(key)
 for _,k in ipairs(M.skills) do if k.key==key then return k end end
end
local function tuition(s)
 if s.edu<12 then return M.schools[s.career.school].cost end
 return M.colleges[s.career.college].cost
end
function M.tuition(s) return tuition(s) end
function M.interviewChance(s,id)
 local j=M.jobs[id]; if not j then return 0 end
 local skill=j.skill and s.career.skills[j.skill] or s.intel
 return math.min(95,math.max(15,math.floor(20+s.charisma*.35+skill*.45+math.min(s.edu,16)+places.jobBonus(s,j))))
end
local function fail(msg) return false,msg end
function M.available(s,id,arg)
 local c=s.career
 if id=='study' then
  -- The old engine requires R$500 for university; the selected public option replaces that fee.
  if not s.alive or s.actions<1 or s.studied or s.edu>=16 then return fail('Estudo indisponível neste ano.') end
  if s.edu>=12 and s.age<18 then return fail('Universidade disponível aos 18 anos.') end
  if s.money<tuition(s) then return fail('Saldo insuficiente para a instituição escolhida.') end
  return true
 elseif id=='school' or id=='college' then
  if not s.alive or s.actions<1 or (arg~=1 and arg~=2) then return fail('Escolha uma instituição válida.') end
  if s.studied then return fail('Troque a instituição no próximo ano.') end
  if id=='school' and (s.edu>=12 or c.school==arg) then return fail('Escola indisponível ou já selecionada.') end
  if id=='college' and (s.edu<12 or s.edu>=16 or s.age<18 or c.college==arg) then return fail('Universidade indisponível ou já selecionada.') end
  return true
 elseif id=='train' then
  local k=skillBy(arg)
  if not s.alive or s.actions<1 or s.age<10 or not k then return fail('Cursos a partir dos 10 anos, com uma ação disponível.') end
  if s.money<k.cost or c.skills[arg]>=100 then return fail('Saldo insuficiente ou habilidade máxima.') end
  return true
 elseif id=='job' then
  local ok,why=base.available(s,id,arg); if not ok then return ok,why end
  local j=M.jobs[arg]
  if j.skill and c.skills[j.skill]<j.level then return fail('Habilidade exigida: '..j.level..'.') end
  return true
 elseif id=='work' or id=='promote' or id=='quit' then
  if not s.alive or s.actions<1 or s.job==0 or s.economy.retired then return fail('É necessário estar trabalhando.') end
  if id=='promote' and (c.rank>=3 or c.tenure<2*c.rank or c.performance<75) then return fail('Requer desempenho 75 e experiência de '..(2*c.rank)..' anos no cargo.') end
  return true
 end
 return base.available(s,id,arg)
end
local function resetJob(c) c.rank=1; c.tenure=0; c.performance=50 end
function M.act(s,id,arg)
 local ok,why=M.available(s,id,arg); if not ok then return false,why end
 local c=s.career; local msg
 if id=='study' then
  local cost=tuition(s); s.money=s.money-cost; s.edu=s.edu+1; s.studied=true
  s.intel=clamp(s.intel+math.random(3,7)+(cost>0 and 2 or 0))
  c.skills.science=clamp(c.skills.science+3); c.skills.communication=clamp(c.skills.communication+2)
  msg='Ano letivo concluído. Custo: R$ '..cost..'.'
 elseif id=='school' or id=='college' then
  c[id]=arg; msg='Instituição alterada: '..(id=='school' and M.schools[arg].label or M.colleges[arg].label)..'.'
 elseif id=='train' then
  local k=skillBy(arg); s.money=s.money-k.cost; c.skills[arg]=clamp(c.skills[arg]+math.random(8,14))
  if c.skills[arg]>=50 and not c.certificates[arg] then c.certificates[arg]=true; log(s,'Certificado obtido: '..k.label..'.') end
  msg='Curso concluído: '..k.label..' ('..c.skills[arg]..'/100).'
 elseif id=='job' then
  c.applications=c.applications+1
  if math.random(100)<=M.interviewChance(s,arg) then
   local worked,result=base.act(s,id,arg)
   if worked then resetJob(c) end
   return worked,result
  end
  c.rejections=c.rejections+1; msg='Entrevista não aprovada. Você pode tentar novamente.'
 elseif id=='work' then
  c.performance=clamp(c.performance+math.random(14,23)); s.happy=clamp(s.happy-4)
  local j=M.jobs[s.job]; if j.skill then c.skills[j.skill]=clamp(c.skills[j.skill]+3) end
  msg='Você se dedicou ao trabalho. Desempenho: '..c.performance..'/100.'
 elseif id=='promote' then
  c.rank=c.rank+1; c.performance=60; msg='Promoção recebida! Novo salário mensal: R$ '..M.monthlyPay(s)..'.'
 elseif id=='quit' then
  s.job=0; resetJob(c); msg='Você pediu demissão.'
 else
  local worked,result=base.act(s,id,arg)
  if worked and id=='retire' then resetJob(c) end
  return worked,result
 end
 s.actions=s.actions-1; log(s,msg); return true,msg
end
function M.advance(s)
 local ok,msg=base.advance(s); if not ok then return ok,msg end
 local c=s.career
 if s.job>0 then
  c.tenure=c.tenure+1; c.performance=clamp(c.performance-math.random(4,10))
  if s.alive and math.random(100)<=(c.performance<30 and 25 or 2) then
   log(s,'Você foi demitido(a) do cargo de '..M.jobs[s.job].title..'.')
   s.job=0; resetJob(c); s.happy=clamp(s.happy-10)
  end
 end
 return true
end
function M.succeed(s,index)
 local ok,msg=base.succeed(s,index)
 if ok then s.career=nil; init(s) end
 return ok,msg
end
return M
