-- Local clubs and a personal friendship circle. Membership uses persistent NPC IDs.
local base=require('romance')
local P=require('places')
local M=setmetatable({},{__index=base})
M.clubs={
 {name='Clube de leitura',interests={'Leitura','Arte'},cost=40,skill='intel'},
 {name='Clube esportivo',interests={'Esporte','Natureza'},cost=60,skill='strength'},
 {name='Clube de arte',interests={'Arte','Música'},cost=50,skill='creative'},
 {name='Clube de tecnologia',interests={'Tecnologia','Jogos'},cost=50,skill='technology'},
 {name='Clube de culinária',interests={'Culinária'},cost=70,skill='cooking'}
}
local function clamp(x) return math.max(0,math.min(100,x)) end
local function has(t,value) for _,v in ipairs(t) do if v==value then return true end end return false end
local function init(s)
 if not s.circles then s.circles={city=s.location.city,memberships={},friends={},meetings=0,parties=0,invites=0,lastParty=-1,lastMeeting={},history={}} end
 local c=s.circles
 if c.city~=s.location.city then c.city=s.location.city; c.memberships={}; c.lastMeeting={} end
 local alive={}; for _,n in ipairs(s.npcs) do if n.alive then alive[n.uid]=true end end
 for i=#c.friends,1,-1 do if not alive[c.friends[i]] then table.remove(c.friends,i) end end
 return s
end
function M.new() return init(base.new()) end
function M.decode(raw) local s=base.decode(raw); if s then return init(s) end end
local function localPerson(s,n) return n.alive and n.location.city==s.location.city end
function M.clubRoster(s,id)
 local d=M.clubs[id]; local result={}
 if not d then return result end
 for i,n in ipairs(s.npcs) do
  if localPerson(s,n) and n.age>=6 then
   for _,interest in ipairs(n.socialProfile.interests) do
    if has(d.interests,interest) then result[#result+1]={index=i,person=n}; break end
   end
  end
 end
 return result
end
function M.circleRoster(s)
 local list={}
 for i,n in ipairs(s.npcs) do if has(s.circles.friends,n.uid) then list[#list+1]={index=i,person=n,localMember=localPerson(s,n)} end end
 return list
end
function M.clubCost(s,id) local d=M.clubs[id]; return d and P.expense(s,d.cost) end
function M.partyCost(s) return P.expense(s,120) end
local function note(s,msg)
 local h=s.circles.history; table.insert(h,1,{age=s.age,text=msg}); if #h>12 then table.remove(h) end
 table.insert(s.log,1,{age=s.age,text=msg}); if #s.log>70 then table.remove(s.log) end
end
local function strengthen(s,i,gain,msg)
 local n=s.npcs[i]; local r=base.relationship(s,i)
 n.bond=clamp(n.bond+gain); r.affinity=n.bond; r.trust=clamp(r.trust+3); r.tension=clamp(r.tension-2); r.lastContact=s.social.year
 table.insert(r.memories,1,{year=s.social.year,text=msg}); if #r.memories>8 then table.remove(r.memories) end
end
local actions={club_join=true,club_leave=true,club_meet=true,circle_add=true,circle_remove=true,circle_party=true}
local function fail(t) return false,t end
function M.available(s,id,arg)
 if not actions[id] then return base.available(s,id,arg) end
 if not s.alive or s.events.pending or s.age<6 then return fail('Atividade indisponível nesta fase.') end
 local c=s.circles
 if id=='club_leave' then return c.memberships[arg]==true,'Não participa deste clube.' end
 if id=='circle_remove' then local n=s.npcs[arg]; return n and has(c.friends,n.uid) or false,'Contato fora do círculo.' end
 if s.actions<1 then return fail('É necessária uma ação livre.') end
 if id=='club_join' or id=='club_meet' then
  if not M.clubs[arg] then return fail('Clube inválido.') end
  if id=='club_join' then
   if c.memberships[arg] then return fail('Já participa deste clube.') end
   local count=0; for _,v in pairs(c.memberships) do if v then count=count+1 end end
   if count>=3 then return fail('Limite de três clubes.') end
  else
   if not c.memberships[arg] or c.lastMeeting[arg]==s.social.year then return fail('Requer inscrição e uma reunião anual por clube.') end
  end
  if s.money<M.clubCost(s,arg) then return fail('Saldo insuficiente.') end
 elseif id=='circle_add' then
  local n=s.npcs[arg]
  if not n or not localPerson(s,n) or n.relation~='Amizade' or has(c.friends,n.uid) or #c.friends>=6 or n.bond<55 or base.relationship(s,arg).trust<45 then return fail('Requer amizade local, afinidade 55, confiança 45 e espaço no círculo.') end
 elseif id=='circle_party' then
  if c.lastParty==s.social.year or s.money<M.partyCost(s) then return fail('Saldo insuficiente ou encontro já realizado neste ano.') end
  local count=0; for _,v in ipairs(M.circleRoster(s)) do if v.localMember then count=count+1 end end
  if count<2 then return fail('Requer dois amigos na sua cidade.') end
 end
 return true
end
function M.act(s,id,arg)
 if not actions[id] then local ok,msg=base.act(s,id,arg); if ok then init(s) end; return ok,msg end
 local ok,msg=M.available(s,id,arg); if not ok then return ok,msg end
 local c=s.circles
 if id=='club_leave' then c.memberships[arg]=nil; note(s,'Você saiu do '..M.clubs[arg].name..'.'); return true,'Inscrição encerrada.' end
 if id=='circle_remove' then
  local uid=s.npcs[arg].uid; for i,v in ipairs(c.friends) do if v==uid then table.remove(c.friends,i); break end end
  return true,'Contato retirado do círculo.'
 end
 if id=='club_join' then
  s.money=s.money-M.clubCost(s,arg); c.memberships[arg]=true; msg='Você entrou no '..M.clubs[arg].name..'.'
 elseif id=='club_meet' then
  local d=M.clubs[arg]; s.money=s.money-M.clubCost(s,arg)
  c.lastMeeting[arg]=s.social.year; c.meetings=c.meetings+1
  local roster=M.clubRoster(s,arg); local count=0
  for _,v in ipairs(roster) do if count<3 then strengthen(s,v.index,5,'Vocês participaram de uma atividade no clube.'); count=count+1 end end
  if d.skill=='intel' or d.skill=='strength' then s[d.skill]=clamp(s[d.skill]+3) else s.career.skills[d.skill]=clamp(s.career.skills[d.skill]+5) end
  s.happy=clamp(s.happy+5); msg='Você participou de uma reunião do '..d.name..'.'
 elseif id=='circle_add' then
  local n=s.npcs[arg]; c.friends[#c.friends+1]=n.uid; msg=n.name..' entrou no seu círculo de amizade.'
 else
  s.money=s.money-M.partyCost(s); c.lastParty=s.social.year; c.parties=c.parties+1
  for _,v in ipairs(M.circleRoster(s)) do if v.localMember then strengthen(s,v.index,8,'Vocês se encontraram com o círculo de amigos.') end end
  s.happy=clamp(s.happy+10); s.wellness.stress=clamp(s.wellness.stress-8); msg='Você organizou um encontro com seus amigos.'
 end
 s.actions=s.actions-1; note(s,msg); base.refresh(s); return true,msg
end
function M.advance(s)
 local ok,msg=base.advance(s); if ok then init(s) end; return ok,msg
end
function M.succeed(s,i)
 local ok,msg=base.succeed(s,i); if ok then s.circles=nil; init(s) end; return ok,msg
end
return M
