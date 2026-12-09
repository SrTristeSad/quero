-- Social simulation. Relationships use stable family IDs instead of array positions.
local base=require('wellness')
local M=setmetatable({},{__index=base})
M.interests={'Arte','Tecnologia','Esporte','Música','Culinária','Natureza','Jogos','Leitura'}
M.goals={'Família','Carreira','Patrimônio','Aprendizado','Amizades','Bem-estar'}
local function clamp(v) return math.max(0,math.min(100,v)) end
local function pick(t) return t[math.random(#t)] end
local function log(s,msg)
 table.insert(s.log,1,{age=s.age,text=msg})
 if #s.log>70 then table.remove(s.log) end
end
local function profile(p)
 if not p.socialProfile then
  local interests={}; local first=math.random(#M.interests); local second=math.random(#M.interests-1)
  if second>=first then second=second+1 end
  interests[1]=M.interests[first]; interests[2]=M.interests[second]
  p.socialProfile={interests=interests,goal=pick(M.goals),personality=p.personality or 'Tranquila',progress=0}
 end
 return p.socialProfile
end
local function pairKey(a,b)
 if a>b then a,b=b,a end
 return tostring(a)..':'..tostring(b)
end
local function memory(s,r,txt)
 table.insert(r.memories,1,{year=s.social.year,text=txt})
 if #r.memories>8 then table.remove(r.memories) end
end
local function link(s,a,b,initial)
 local key=pairKey(a.uid,b.uid)
 local r=s.social.links[key]
 if not r then
  local affinity=initial or 40
  r={affinity=affinity,trust=affinity,tension=0,memories={},lastContact=s.social.year}
  s.social.links[key]=r
 end
 return r
end
local function init(s)
 if not s.social then s.social={year=0,links={}} end
 profile(s)
 for _,n in ipairs(s.npcs) do profile(n); link(s,s,n,n.bond) end
 return s
end
function M.new() return init(base.new()) end
function M.decode(raw) local s=base.decode(raw); return s and init(s) or nil end
function M.relationship(s,i)
 local n=s.npcs[i]; if not n then return nil end
 return link(s,s,n,n.bond)
end
function M.compatibility(a,b)
 local pa,pb=profile(a),profile(b)
 local score=45
 for _,x in ipairs(pa.interests) do for _,y in ipairs(pb.interests) do if x==y then score=score+18 end end end
 if pa.goal==pb.goal then score=score+12 end
 if pa.personality==pb.personality then score=score+7 end
 return clamp(score)
end
local function goalProgress(p,job,children,friends)
 local a=profile(p)
 local delta=0
 if a.goal=='Família' then delta=children>0 and 5 or 0
 elseif a.goal=='Carreira' then delta=job and 5 or 0
 elseif a.goal=='Patrimônio' then delta=p.money>=50000 and 5 or 0
 elseif a.goal=='Aprendizado' then delta=(p.edu or 0)>=12 and 5 or 0
 elseif a.goal=='Amizades' then delta=friends>=2 and 5 or 0
 elseif a.goal=='Bem-estar' then delta=p.health>=70 and 5 or 0 end
 a.progress=clamp(a.progress+delta)
end
local function fail(msg) return false,msg end
local actions={gift=true,apologize=true,disagree=true,activity=true,goal=true,interest=true}
function M.available(s,id,arg)
 if not actions[id] then
  local ok,why=base.available(s,id,arg); if not ok then return ok,why end
  if id=='date' then local r=M.relationship(s,arg); if r.trust<45 or r.tension>55 then return fail('É preciso construir confiança e resolver os conflitos.') end end
  return true
 end
 if not s.alive or s.actions<1 then return fail('É necessária uma ação disponível.') end
 if id=='goal' then
  if not M.goals[arg] or M.goals[arg]==s.socialProfile.goal then return fail('Escolha um novo objetivo.') end
 elseif id=='interest' then
  if not M.interests[arg] or s.socialProfile.interests[1]==M.interests[arg] or s.socialProfile.interests[2]==M.interests[arg] then return fail('Escolha um interesse diferente.') end
 else
  local n=s.npcs[arg]; if not n or not n.alive then return fail('Pessoa indisponível.') end
  local r=M.relationship(s,arg)
  if id=='gift' and s.money<100 then return fail('Presente: R$ 100.') end
  if id=='apologize' and r.tension==0 then return fail('Não há conflito a resolver.') end
 end
 return true
end
function M.act(s,id,arg)
 local ok,why=M.available(s,id,arg); if not ok then return false,why end
 if not actions[id] then
  local worked,msg=base.act(s,id,arg); if not worked then return worked,msg end
  init(s)
  local n=s.npcs[arg or 0]
  if n and (id=='talk' or id=='date' or id=='marry' or id=='breakup' or id=='child') then
   local r=M.relationship(s,arg); r.affinity=n.bond; r.lastContact=s.social.year
   if id=='talk' then r.trust=clamp(r.trust+6); r.tension=clamp(r.tension-4)
   elseif id=='breakup' then r.trust=clamp(r.trust-12); r.tension=clamp(r.tension+15)
   else r.trust=clamp(r.trust+8) end
   memory(s,r,msg)
  end
  return worked,msg
 end
 local msg
 if id=='goal' then s.socialProfile.goal=M.goals[arg]; s.socialProfile.progress=0; msg='Novo objetivo: '..M.goals[arg]..'.'
 elseif id=='interest' then s.socialProfile.interests[2]=M.interests[arg]; msg='Novo interesse: '..M.interests[arg]..'.'
 else
  local n=s.npcs[arg]; local r=M.relationship(s,arg)
  if id=='gift' then s.money=s.money-100; n.bond=clamp(n.bond+8); r.trust=clamp(r.trust+3); msg='Você presenteou '..n.name..'.'
  elseif id=='activity' then local gain=math.floor(M.compatibility(s,n)/12)+3; n.bond=clamp(n.bond+gain); r.trust=clamp(r.trust+5); r.tension=clamp(r.tension-7); s.happy=clamp(s.happy+5); msg='Você compartilhou uma atividade com '..n.name..'.'
  elseif id=='disagree' then n.bond=clamp(n.bond-12); r.trust=clamp(r.trust-10); r.tension=clamp(r.tension+20); msg='Você discutiu com '..n.name..'.'
  elseif id=='apologize' then local gain=math.min(r.tension,15); r.tension=clamp(r.tension-gain); r.trust=clamp(r.trust+6); n.bond=clamp(n.bond+5); msg='Você tentou se reconciliar com '..n.name..'.' end
  r.affinity=n.bond; r.lastContact=s.social.year; memory(s,r,msg)
 end
 s.actions=s.actions-1; log(s,msg); return true,msg
end
function M.status(s,i)
 local n=s.npcs[i]; if not n then return '' end
 local r=M.relationship(s,i)
 if not n.alive then return 'Falecido(a)' end
 if r.tension>=65 or n.bond<=15 then return 'Rivalidade' end
 if r.tension>=35 then return 'Em conflito' end
 if n.bond>=80 and r.trust>=65 then return 'Vínculo forte' end
 if n.bond>=60 then return 'Próximos' end
 return 'Distantes'
end
function M.advance(s)
 if not s.alive then return fail('Esta vida terminou.') end
 local ok,msg=base.advance(s); if not ok then return ok,msg end
 s.social.year=s.social.year+1; init(s)
 local living={}; local friends,children=0,0
 for i,n in ipairs(s.npcs) do
  local r=M.relationship(s,i)
  if n.alive then
   living[#living+1]=n
   if s.social.year-r.lastContact>=4 then r.trust=clamp(r.trust-2) end
   r.tension=clamp(r.tension-2)
   if s.alive and math.random(100)<=5 then
    local good=math.random(100)<=M.compatibility(s,n)
    local delta=good and 5 or -6
    n.bond=clamp(n.bond+delta); r.trust=clamp(r.trust+delta); if not good then r.tension=clamp(r.tension+10) end
    local event=good and n.name..' demonstrou carinho por você.' or n.name..' teve um desentendimento com você.'
    memory(s,r,event); log(s,event)
   end
   if s.alive and s.partner==i and r.tension>=35 and math.random(100)<=12 then
    r.tension=clamp(r.tension+10)
    memory(s,r,'Uma crise de confiança afetou o relacionamento.')
    log(s,'Uma crise de confiança afetou sua relação com '..n.name..'.')
   end
   if n.relation=='Amizade' and n.bond>=60 then friends=friends+1 end
   for _,id in ipairs(n.parents or {}) do if id==s.uid then children=children+1; break end end
  end
  r.affinity=n.bond
 end
 -- Bounded NPC-to-NPC interactions. No full population cross product.
 if #living>=2 then
  for step=1,math.min(8,#living) do
   local i=math.random(#living); local j=math.random(#living-1); if j>=i then j=j+1 end
   local a,b=living[i],living[j]; local r=link(s,a,b,40)
   local good=math.random(100)<=M.compatibility(a,b)
   local delta=good and 6 or -7
   r.affinity=clamp(r.affinity+delta); r.trust=clamp(r.trust+delta)
   r.tension=clamp(r.tension+(good and -4 or 8)); r.lastContact=s.social.year
   if good and r.affinity>=65 then memory(s,r,a.name..' e '..b.name..' fortaleceram a amizade.')
   elseif not good and r.tension>=35 then memory(s,r,a.name..' e '..b.name..' entraram em conflito.') end
  end
 end
 for _,n in ipairs(living) do
  local count=0
  for _,child in ipairs(living) do for _,id in ipairs(child.parents or {}) do if id==n.uid then count=count+1; break end end end
  local contacts=0
  for _,other in ipairs(living) do if other~=n then local r=s.social.links[pairKey(n.uid,other.uid)]; if r and r.affinity>=60 then contacts=contacts+1 end end end
  goalProgress(n,n.job~='Sem emprego' and n.job~='Aposentado(a)',count,contacts)
 end
 if s.alive then goalProgress(s,s.job>0,children,friends) end
 return true
end
function M.succeed(s,index)
 local heir=s.npcs[index]; local heirProfile=heir and heir.socialProfile
 local oldProfile=s.socialProfile
 local ok,msg=base.succeed(s,index); if not ok then return ok,msg end
 s.socialProfile=heirProfile; profile(s)
 s.npcs[index].socialProfile=oldProfile
 for _,n in ipairs(s.npcs) do
  profile(n); local r=link(s,s,n,40); n.bond=r.affinity
 end
 return true,msg
end
return M
