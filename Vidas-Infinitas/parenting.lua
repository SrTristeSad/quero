-- Family care layer. Adoption is fictional gameplay, not a real legal procedure.
local base=require('presentation')
local M=setmetatable({},{__index=base})
local function clamp(x) return math.max(0,math.min(100,x)) end
local function has(t,id) for _,v in ipairs(t or {}) do if v==id then return true end end return false end
local function log(s,text)
 table.insert(s.log,1,{age=s.age,text=text}); if #s.log>70 then table.remove(s.log) end
end
local function child(s,n) return n and has(n.parents,s.uid) end
local function sibling(s,n)
 if child(s,n) or has(s.parents,n.uid) then return false end
 for _,id in ipairs(s.parents or {}) do if has(n.parents,id) then return true end end
 return false
end
function M.siblings(s)
 local t={}; for i,n in ipairs(s.npcs) do if sibling(s,n) then t[#t+1]={person=n,index=i} end end; return t
end
local function care(n)
 if not n.care then n.care={support=55,learning=50,wellbeing=60,conflict=0,years=0} end
 return n.care
end
local function init(s)
 s.familyCare=s.familyCare or {adoptions=0}
 for _,n in ipairs(s.npcs) do
  if #(n.parents or {})>0 then care(n) end
  if sibling(s,n) then n.relation='Irmão(ã)' end
 end
 return s
end
function M.new() return init(base.new()) end
function M.decode(raw) local s=base.decode(raw); if s then return init(s) end end
function M.childCare(s,i) local n=s.npcs[i]; if child(s,n) then return care(n) end end
local function fail(t) return false,t end
local function dependents(s)
 local n=0; for _,p in ipairs(s.npcs) do if child(s,p) and p.alive and p.age<18 then n=n+1 end end; return n
end
M.adoptionCost=2000
local actions={adopt=true,care_time=true,care_study=true,care_health=true,care_listen=true}
function M.available(s,id,arg)
 if not actions[id] then return base.available(s,id,arg) end
 if not s.alive or s.events.pending or s.actions<1 then return fail('Resolva as pendências e tenha uma ação disponível.') end
 if id=='adopt' then
  if s.age<25 or s.age>65 then return fail('Disponível entre 25 e 65 anos neste jogo.') end
  if #s.npcs>=120 or dependents(s)>=5 then return fail('Limite de dependentes ou população atingido.') end
  if s.money<M.adoptionCost then return fail('Reserva familiar insuficiente.') end
  if s.familyCare.adoptionYear==s.social.year then return fail('Aguarde o próximo ano.') end
  if type(arg)~='number' or arg%1~=0 or arg<1 or arg>3 then return fail('Escolha uma faixa de idade.') end
  return true
 end
 local n=s.npcs[arg]
 if not child(s,n) or not n.alive or n.age>=18 then return fail('Escolha um filho menor de idade.') end
 local cost=id=='care_study' and 300 or id=='care_health' and 250 or 0
 if s.money<cost then return fail('Saldo insuficiente.') end
 return true
end
local names={'Ana','Beatriz','Caio','Clara','Daniel','Elisa','Gabriel','Helena','Isaac','Júlia','Lucas','Marina','Nina','Rafael','Sofia','Tiago'}
function M.act(s,id,arg)
 if not actions[id] then local ok,msg=base.act(s,id,arg); if ok then init(s) end; return ok,msg end
 local ok,msg=M.available(s,id,arg); if not ok then return ok,msg end
 if id=='adopt' then
  local lo,hi=0,4
  if arg==2 then lo,hi=5,9 elseif arg==3 then lo,hi=10,15 end
  local age=math.random(lo,hi); local g={}
  for _,k in ipairs({'health','intel','strength','charisma'}) do g[k]=math.random(40,85) end
  local surname=s.name:match('([^ ]+)$') or 'Silva'
  local n={uid=s.nextId,name=names[math.random(#names)]..' '..surname,age=age,alive=true,health=g.health,money=0,parents={s.uid},genes=g,edu=math.max(0,age-6),mate=0,married=false,personality='Tranquila',job='Sem emprego',bond=70,relation='Filho(a)',adopted=true,location={city=s.location.city,district=s.location.district}}
  local mate=s.npcs[s.partner]; if s.married and mate and mate.alive then n.parents[2]=mate.uid end
  s.nextId=s.nextId+1; table.insert(s.npcs,n); care(n)
  base.compatibility(s,n); base.relationship(s,#s.npcs)
  s.money=s.money-M.adoptionCost; s.familyCare.adoptions=s.familyCare.adoptions+1; s.familyCare.adoptionYear=s.social.year
  s.happy=clamp(s.happy+5); msg='Sua família acolheu '..n.name..' por adoção.'
 else
  local n=s.npcs[arg]; local c=care(n); local r=base.relationship(s,arg)
  if id=='care_time' then c.support=clamp(c.support+12); c.wellbeing=clamp(c.wellbeing+8); n.bond=clamp(n.bond+8); msg='Você passou tempo de qualidade com '..n.name..'.'
  elseif id=='care_study' then s.money=s.money-300; c.learning=clamp(c.learning+15); msg='Você apoiou os estudos de '..n.name..'.'
  elseif id=='care_health' then s.money=s.money-250; c.wellbeing=clamp(c.wellbeing+12); n.health=clamp(n.health+8); msg='Você cuidou da saúde de '..n.name..'.'
  else c.conflict=clamp(c.conflict-18); c.support=clamp(c.support+8); r.trust=clamp(r.trust+8); r.tension=clamp(r.tension-8); msg='Você ouviu e conversou com '..n.name..'.' end
  r.affinity=n.bond; r.lastContact=s.social.year
  table.insert(r.memories,1,{year=s.social.year,text=msg}); if #r.memories>8 then table.remove(r.memories) end
 end
 s.actions=s.actions-1; log(s,msg); base.refresh(s); init(s); return true,msg
end
function M.advance(s)
 local ok,msg=base.advance(s); if not ok then return ok,msg end
 init(s)
 if s.alive then
  for i,n in ipairs(s.npcs) do
   if child(s,n) and n.alive and n.age<18 then
    local c=care(n); c.years=c.years+1
    c.support=clamp(c.support-2); c.learning=clamp(c.learning-1)
    c.wellbeing=clamp(c.wellbeing+(c.support>=65 and 2 or -2))
    if n.age>=12 and math.random(100)<=20 then c.conflict=clamp(c.conflict+8); log(s,n.name..' precisa de diálogo e apoio nesta fase.') end
    if n.age>=7 and c.learning>=70 and n.edu<math.min(12,n.age-6) and math.random(100)<=30 then n.edu=n.edu+1 end
    if c.support>=70 then n.bond=clamp(n.bond+2); base.relationship(s,i).affinity=n.bond end
   end
  end
 end
 return true,msg
end
function M.succeed(s,i)
 local heir=s.npcs[i]; local own=heir and heir.care; local oldCare=s.care; local oldAdopted=s.adopted
 local ok,msg=base.succeed(s,i)
 if ok then
  s.familyCare={adoptions=0}; s.care=own; s.adopted=heir.adopted
  s.npcs[i].care=oldCare; s.npcs[i].adopted=oldAdopted
  if own then s.happy=clamp(math.floor((s.happy+own.wellbeing)/2)); s.intel=clamp(math.floor((s.intel+own.learning)/2)) end
  init(s)
 end
 return ok,msg
end
return M
