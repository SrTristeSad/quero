-- Optional leisure activities. All costs and rewards are fictional.
local base=require('civic')
local P=require('places')
local M=setmetatable({},{__index=base})
M.hobbies={
 {name='Esporte',interest='Esporte',cost=80,age=6,skill='strength'},
 {name='Arte',interest='Arte',cost=60,age=6,skill='creative'},
 {name='Música',interest='Música',cost=100,age=6,skill='creative'},
 {name='Jogos',interest='Jogos',cost=50,age=6,skill='technology'},
 {name='Leitura',interest='Leitura',cost=30,age=6,skill='intel'},
 {name='Culinária',interest='Culinária',cost=70,age=10,skill='cooking'}
}
local function clamp(x) return math.max(0,math.min(100,x)) end
local function init(s)
 if not s.leisure then s.leisure={levels={},lastContest={},wins=0,visits={},history={},outings=0} end
 for i=1,#M.hobbies do if s.leisure.levels[i]==nil then s.leisure.levels[i]=0 end end
 return s
end
function M.new() return init(base.new()) end
function M.decode(raw) local s=base.decode(raw); if s then return init(s) end end
function M.practiceCost(s,i) local h=M.hobbies[i]; return h and P.expense(s,h.cost) end
function M.travelCost(s,i)
 local c=P.cities[i]; if not c then return nil end
 return P.expense(s,math.floor(c.move/2)+300)
end
local function record(s,msg)
 local l=s.leisure
 table.insert(l.history,1,{age=s.age,text=msg}); if #l.history>12 then table.remove(l.history) end
 table.insert(s.log,1,{age=s.age,text=msg}); if #s.log>70 then table.remove(s.log) end
end
local actions={practice=true,contest=true,trip=true,outing=true}
local function fail(msg) return false,msg end
function M.available(s,id,arg)
 if not actions[id] then return base.available(s,id,arg) end
 if not s.alive or s.events.pending or s.actions<1 then return fail('Requer uma ação livre e nenhuma decisão pendente.') end
 if id=='outing' then
  if s.age<6 or s.money<P.expense(s,40) then return fail('Passeio indisponível.') end
  return true
 end
 if type(arg)~='number' or arg%1~=0 then return fail('Escolha inválida.') end
 if id=='trip' then
  local cost=M.travelCost(s,arg)
  if s.age<18 or not cost or arg==s.location.city or s.money<cost then return fail('Viagem indisponível: idade, destino ou saldo.') end
  return true
 end
 local h=M.hobbies[arg]
 if not h or s.age<h.age then return fail('Atividade indisponível.') end
 if id=='practice' then
  if s.leisure.levels[arg]>=100 or s.money<M.practiceCost(s,arg) then return fail('Saldo insuficiente ou nível máximo.') end
 else
  if s.age<12 or s.leisure.levels[arg]<35 or s.leisure.lastContest[arg]==s.social.year or s.wellness.energy<20 then return fail('Requer 12 anos, nível 35, energia 20 e uma competição por ano.') end
 end
 return true
end
function M.act(s,id,arg)
 if not actions[id] then return base.act(s,id,arg) end
 local ok,msg=M.available(s,id,arg); if not ok then return ok,msg end
 local l=s.leisure; local h=M.hobbies[arg]
 if id=='practice' then
  s.money=s.money-M.practiceCost(s,arg)
  local gain=8
  for _,v in ipairs(s.socialProfile.interests) do if v==h.interest then gain=gain+4; break end end
  l.levels[arg]=clamp(l.levels[arg]+gain)
  if h.skill=='strength' or h.skill=='intel' then s[h.skill]=clamp(s[h.skill]+3) else s.career.skills[h.skill]=clamp(s.career.skills[h.skill]+4) end
  s.happy=clamp(s.happy+5); s.wellness.energy=clamp(s.wellness.energy-5)
  msg='Você praticou '..h.name..'.'
 elseif id=='contest' then
  l.lastContest[arg]=s.social.year; s.wellness.energy=clamp(s.wellness.energy-15)
  local chance=math.min(85,20+math.floor(l.levels[arg]*65/100))
  if math.random(100)<=chance then
   l.wins=l.wins+1; s.money=s.money+350; s.civic.reputation=clamp(s.civic.reputation+3); s.happy=clamp(s.happy+8)
   msg='Você venceu uma competição de '..h.name..' e recebeu R$ 350.'
  else s.happy=clamp(s.happy+2); msg='Você participou de uma competição de '..h.name..'.' end
  l.levels[arg]=clamp(l.levels[arg]+3)
 elseif id=='trip' then
  s.money=s.money-M.travelCost(s,arg); l.visits[arg]=(l.visits[arg] or 0)+1
  s.happy=clamp(s.happy+12); s.wellness.stress=clamp(s.wellness.stress-12); s.wellness.energy=clamp(s.wellness.energy-8)
  msg='Você visitou '..P.cities[arg].name..' e voltou para casa.'
 else
  s.money=s.money-P.expense(s,40); l.outings=l.outings+1
  s.happy=clamp(s.happy+8); s.wellness.stress=clamp(s.wellness.stress-8); msg='Você aproveitou um passeio de lazer.'
 end
 s.actions=s.actions-1; record(s,msg); base.refresh(s); return true,msg
end
function M.succeed(s,i)
 local ok,msg=base.succeed(s,i); if ok then s.leisure=nil; init(s) end; return ok,msg
end
return M
