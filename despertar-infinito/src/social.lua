-- Directed relationships and bounded memories; no character objects stored in links.
local M={memoryLimit=24}
M.interests={"Treinamento","Comercio","Exploracao","Tecnologia","Arte","Culinaria"}
M.actions={
 {id="talk",name="Conversar / enviar mensagem"},
 {id="hobby",name="Praticar interesse em comum"},
 {id="help",name="Oferecer ajuda"},
 {id="gift",name="Presentear (25 creditos)"},
 {id="challenge",name="Desafiar para competicao amistosa"},
 {id="criticize",name="Criticar"}
}
local function clamp(v) return math.max(-100,math.min(100,v)) end
function M.init(p,id,rng)
 rng=rng or math.random
 assert(p.socialId or id,"ID social obrigatorio")
 p.socialId=p.socialId or id
 if not p.personality then
  p.personality={sociability=rng(20,90),empathy=rng(20,90),ambition=rng(20,90)}
 end
 if not p.interests then
  local a=rng(1,#M.interests)
  local b=rng(1,#M.interests-1)
  if b>=a then b=b+1 end
  p.interests={M.interests[a],M.interests[b]}
 end
 p.relations=p.relations or {}
end
function M.relation(p,other)
 local r=p.relations[other.socialId]
 if not r then
  r={affinity=0,trust=0,rivalry=0,memories={},lastMonth=-1}
  p.relations[other.socialId]=r
 end
 return r
end
function M.common(a,b)
 local n=0
 for _,x in ipairs(a.interests) do for _,y in ipairs(b.interests) do if x==y then n=n+1 end end end
 return n
end
function M.label(r)
 if r.affinity<=-35 then return "Inimizade" end
 if r.rivalry>=40 then return "Rivalidade" end
 if r.affinity>=65 and r.trust>=40 then return "Amizade forte" end
 if r.affinity>=25 then return "Amizade" end
 if #r.memories>0 then return "Conhecido" end
 return "Desconhecido"
end
local function remember(p,other,kind,month,affinity,trust,rivalry)
 local r=M.relation(p,other)
 r.affinity=clamp(r.affinity+affinity)
 r.trust=clamp(r.trust+trust)
 r.rivalry=math.max(0,math.min(100,r.rivalry+rivalry))
 r.lastMonth=month
 r.memories[#r.memories+1]={month=month,kind=kind,affinity=affinity}
 if #r.memories>M.memoryLimit then table.remove(r.memories,1) end
end
M.record=remember
function M.interact(a,b,action,month,rng)
 if not a or not b or a==b or a.socialId==b.socialId then return false,"Pessoa invalida." end
 rng=rng or math.random
 local r=M.relation(a,b)
 if r.lastMonth==month then return false,"Ja interagiram neste mes." end
 local common=M.common(a,b)
 local sameCity=a.cityId==b.cityId
 local delta,trust,rivalry
 if action=="talk" then
  delta=3+common*3+math.floor(b.personality.sociability/30);trust=2;rivalry=0
 elseif action=="hobby" then
  if not sameCity or common==0 then return false,"Requer mesma cidade e interesse em comum." end
  delta=9+common*3;trust=4;rivalry=-2
 elseif action=="help" then
  if not sameCity then return false,"A ajuda presencial requer mesma cidade." end
  delta=8+math.floor(b.personality.empathy/20);trust=9;rivalry=-3
 elseif action=="gift" then
  if not sameCity or a.money<25 then return false,"Requer mesma cidade e 25 creditos." end
  a.money=a.money-25;b.money=b.money+25
  delta=8;trust=3;rivalry=0
 elseif action=="challenge" then
  if not sameCity or not a.awakened or not b.awakened or (a.recovery or 0)>0 or (b.recovery or 0)>0 then return false,"Requer despertados recuperados na mesma cidade." end
  delta=b.personality.ambition>=50 and 5 or -3;trust=1;rivalry=12
 elseif action=="criticize" then
  delta=-12;trust=-8;rivalry=7
 else return false,"Acao invalida." end
 -- Each direction reacts according to its own personality.
 local response=delta>0 and math.floor((a.personality.empathy-50)/20) or 0
 remember(a,b,action,month,delta+response,trust,rivalry)
 remember(b,a,action,month,delta,trust,rivalry)
 return true,b.name..": "..M.label(M.relation(b,a)).." (afinidade "..M.relation(b,a).affinity..")."
end
function M.tick(npcs,month,rng)
 rng=rng or math.random
 local used={}
 for _,a in ipairs(npcs) do
  if not used[a.socialId] and rng(1,100)<=a.personality.sociability then
   local options={}
   for _,b in ipairs(npcs) do
    if b~=a and not used[b.socialId] and ((a.relations[b.socialId] or {}).lastMonth~=month) then options[#options+1]=b end
   end
   if #options>0 then
    local b=options[rng(1,#options)]
    local r=M.relation(a,b)
    local action="talk"
    if r.affinity<0 and rng(1,100)<=25 then action="criticize"
    elseif a.cityId==b.cityId then
     if a.awakened and b.awakened and a.personality.ambition>=60 and (a.recovery or 0)==0 and (b.recovery or 0)==0 and rng(1,100)<=35 then action="challenge"
     elseif M.common(a,b)>0 then action="hobby"
     elseif a.personality.empathy>=60 then action="help" end
    elseif M.common(a,b)==0 and a.personality.empathy<40 and rng(1,100)<=15 then action="criticize" end
    if M.interact(a,b,action,month,rng) then used[a.socialId]=true;used[b.socialId]=true end
   end
  end
 end
end
return M
