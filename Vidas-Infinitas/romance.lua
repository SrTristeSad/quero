-- Adult romance. Interest and consent are independent from friendship affinity.
local base=require('fame')
local P=require('places')
local Family=require('family')
local M=setmetatable({},{__index=base})
M.identities={'Homem','Mulher','Não binário'}
M.preferences={'Qualquer gênero','Homens','Mulheres','Pessoas não binárias','Não buscar romance'}
M.dateStyles={'Passeio tranquilo','Jantar','Atividade cultural'}
local function clamp(v) return math.max(0,math.min(100,v)) end
local function profile(n)
 if not n.romanceProfile then
  local gender=n.relation=='Mãe' and 2 or n.relation=='Pai' and 1 or ((n.uid or 1)%2+1)
  n.romanceProfile={gender=gender,preference=1,style=(n.uid or 1)%3+1}
 end
 return n.romanceProfile
end
local function init(s)
 profile(s)
 s.romance=s.romance or {links={},history={}}
 for _,n in ipairs(s.npcs) do profile(n) end
 return s
end
function M.new() return init(base.new()) end
function M.decode(raw) local s=base.decode(raw); if s then return init(s) end end
local function key(a,b) if a>b then a,b=b,a end; return a..':'..b end
local function link(s,n)
 local k=key(s.uid,n.uid); local r=s.romance.links[k]
 if not r then
  local established=s.mate==n.uid and n.mate==s.uid
  r={interest=established and 80 or 35,dates=established and 1 or 0,rejectedYear=-1,lastDate=-1}
  s.romance.links[k]=r
 end
 return r
end
function M.romanceInfo(s,i)
 local n=s.npcs[i]; if not n then return nil end
 return link(s,n)
end
local function accepts(a,b)
 local p,q=profile(a),profile(b)
 return p.preference==1 or p.preference==q.gender+1
end
local function adultPair(s,n)
 return n and s.alive and n.alive and s.age>=18 and n.age>=18 and not Family.areRelated(s,s,n)
end
local function compatible(s,n) return accepts(s,n) and accepts(n,s) end
local function note(s,n,msg)
 local h=s.romance.history
 table.insert(h,1,{age=s.age,text=msg}); if #h>12 then table.remove(h) end
 table.insert(s.log,1,{age=s.age,text=msg}); if #s.log>70 then table.remove(s.log) end
 if n then
  local index; for i,p in ipairs(s.npcs) do if p==n then index=i; break end end
  local r=index and base.relationship(s,index)
  if r then
   table.insert(r.memories,1,{year=s.social.year,text=msg}); if #r.memories>8 then table.remove(r.memories) end
   r.lastContact=s.social.year
  end
 end
end
function M.dateCost(s,style)
 local costs={0,120,80}; return costs[style] and P.expense(s,costs[style])
end
local function fail(msg) return false,msg end
function M.available(s,id,arg)
 if id~='romance_gender' and id~='romance_preference' and id~='romance_style' and id~='romance_outing' and id~='restore_friendship' and id~='date' and id~='marry' then return base.available(s,id,arg) end
 if not s.alive or s.events.pending or s.age<18 then return fail('Disponível para adultos sem decisões pendentes.') end
 if id=='romance_gender' or id=='romance_preference' or id=='romance_style' then
  local t=id=='romance_gender' and M.identities or id=='romance_preference' and M.preferences or M.dateStyles
  return t[arg]~=nil,'Escolha inválida.'
 end
 local i=type(arg)=='table' and arg.index or arg
 local n=s.npcs[i]
 if not adultPair(s,n) or s.actions<1 then return fail('Requer dois adultos não aparentados e uma ação livre.') end
 local r=link(s,n); local social=base.relationship(s,i)
 if id=='restore_friendship' then
  if n.relation~='Ex-parceria' or n.mate~=0 or social.tension>20 or social.trust<50 then return fail('Requer ex-parceria solteira, confiança 50 e tensão até 20.') end
  return true
 end
 if not compatible(s,n) then return fail('As preferências românticas não são recíprocas.') end
 if id=='marry' then
  if social.trust<70 or social.tension>25 then return fail('Requer confiança 70 e tensão até 25.') end
  return base.available(s,id,i)
 end
 if s.mate~=0 and s.mate~=n.uid or n.mate~=0 and n.mate~=s.uid then return fail('Uma das pessoas já está em outro relacionamento.') end
 if r.rejectedYear==s.social.year then return fail('Respeite a recusa: aguarde outro ano.') end
 if id=='romance_outing' then
  if type(arg)~='table' or not M.dateCost(s,arg.style) or s.money<M.dateCost(s,arg.style) or r.lastDate==s.social.year or n.bond<40 or social.trust<35 or social.tension>45 then return fail('Encontro indisponível: afinidade, confiança, tensão, custo ou limite anual.') end
  if n.relation~='Amizade' and s.mate~=n.uid then return fail('Construa uma amizade primeiro.') end
  return true
 end
 if r.dates<1 or r.interest<60 then return fail('Requer encontro aceito e interesse recíproco 60.') end
 return base.available(s,'date',i)
end
function M.act(s,id,arg)
 if id~='romance_gender' and id~='romance_preference' and id~='romance_style' and id~='romance_outing' and id~='restore_friendship' and id~='date' and id~='marry' then
  local ok,msg=base.act(s,id,arg); if ok then init(s) end; return ok,msg
 end
 local ok,msg=M.available(s,id,arg); if not ok then return ok,msg end
 if id=='romance_gender' or id=='romance_preference' or id=='romance_style' then
  local field=id=='romance_gender' and 'gender' or id=='romance_preference' and 'preference' or 'style'
  profile(s)[field]=arg; return true,'Preferência atualizada.'
 end
 local i=type(arg)=='table' and arg.index or arg; local n=s.npcs[i]
 local r=link(s,n); local social=base.relationship(s,i)
 if id=='romance_outing' then
  r.lastDate=s.social.year
  local score=math.min(95,math.floor((n.bond+social.trust+base.compatibility(s,n))/3)+(arg.style==profile(n).style and 12 or 0))
  if s.mate==n.uid or math.random(100)<=score then
   s.money=s.money-M.dateCost(s,arg.style); r.dates=r.dates+1
   r.interest=clamp(r.interest+(arg.style==profile(n).style and 25 or 15))
   n.bond=clamp(n.bond+10); social.affinity=n.bond; social.trust=clamp(social.trust+8); social.tension=clamp(social.tension-5)
   s.happy=clamp(s.happy+6); msg=n.name..' aceitou o encontro.'
  else r.rejectedYear=s.social.year; msg=n.name..' preferiu não aceitar o encontro.' end
 elseif id=='restore_friendship' then
  n.relation='Amizade'; r.interest=35; r.dates=0
  msg='Vocês concordaram em reconstruir a amizade, sem compromisso romântico.'
 else
  return base.act(s,id,i)
 end
 s.actions=s.actions-1; note(s,n,msg); return true,msg
end
function M.advance(s)
 local ok,msg=base.advance(s); if not ok then return ok,msg end
 init(s)
 if s.alive and s.partner>0 and not s.events.pending then
  local n=s.npcs[s.partner]; local social=base.relationship(s,s.partner)
  if n and n.alive and n.mate==s.uid and social.tension>=85 and math.random(100)<=30 then
   n.relation='Ex-parceria'; n.mate=0; n.married=false
   s.partner=0; s.mate=0; s.married=false
   local r=link(s,n); r.interest=25; r.dates=0; r.rejectedYear=s.social.year
   note(s,n,n.name..' decidiu encerrar o relacionamento.'); s.happy=clamp(s.happy-8)
  end
 end
 return true,msg
end
function M.succeed(s,i)
 local heir=s.npcs[i]; local old=profile(s); local nextProfile=heir and profile(heir)
 local ok,msg=base.succeed(s,i); if not ok then return ok,msg end
 s.romanceProfile=nextProfile; s.npcs[i].romanceProfile=old; init(s); return true,msg
end
return M
