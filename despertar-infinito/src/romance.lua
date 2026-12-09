-- Adult relationships, independent preferences and reciprocal commitments.
local S=require("src.social")
local M={}
M.genders={"Masculino","Feminino","Nao binario"}
M.preferences={"Todos","Masculino","Feminino","Nao binario","Nenhum"}
M.actions={
 {id="flirt",name="Flertar"},
 {id="date",name="Convidar para encontro (20 cr)"},
 {id="commit",name="Pedir em namoro"},
 {id="marry",name="Propor casamento (100 cr)"},
 {id="breakup",name="Terminar relacionamento"}
}
function M.init(p,gender,preference)
 p.gender=p.gender or gender
 p.preference=p.preference or preference
end
local function related(a,b)
 for _,id in ipairs(a.ancestorIds or {}) do if id==b.socialId then return true end end
 for _,id in ipairs(b.ancestorIds or {}) do if id==a.socialId then return true end end
 for _,id in ipairs(a.parentIds or {}) do
  if id==b.socialId then return true end
  for _,other in ipairs(b.parentIds or {}) do if id==other then return true end end
 end
 for _,id in ipairs(b.parentIds or {}) do if id==a.socialId then return true end end
 return false
end
function M.likes(a,b)
 return not a.dead and not b.dead and not a.fatalCause and not b.fatalCause and not related(a,b) and a.age>=18 and b.age>=18 and a.preference~=nil and b.gender~=nil
  and (a.preference=="Todos" or a.preference==b.gender)
end
function M.attraction(a,b)
 return S.relation(a,b).attraction or 0
end
function M.status(p)
 return p.romanticStatus or "Solteiro"
end
local function add(a,b,n)
 local r=S.relation(a,b)
 r.attraction=math.max(0,math.min(100,(r.attraction or 0)+n))
end
local function pair(a,b)
 return a.partnerId==b.socialId and b.partnerId==a.socialId
end
local function record(a,b,action,month,aff,trust)
 S.record(a,b,action,month,aff,trust,0)
 S.record(b,a,action,month,aff,trust,0)
end
local function reject(a,b,action,month)
 record(a,b,action.."_recusado",month,0,0)
 return true,b.name.." recusou a proposta."
end
function M.interact(a,b,action,month,rng)
 if not a or not b or a==b or a.socialId==b.socialId or a.age<18 or b.age<18 then return false,"Pessoa indisponivel." end
 if S.relation(a,b).lastMonth==month then return false,"Ja interagiram neste mes." end
 rng=rng or math.random
 local together=pair(a,b)
 if action=="breakup" then
  if not together then return false,"Nao existe relacionamento." end
  a.partnerId,b.partnerId=nil,nil
  a.romanticStatus,b.romanticStatus=nil,nil
  a.relationshipSince,b.relationshipSince=nil,nil
  add(a,b,-25);add(b,a,-25)
  record(a,b,"breakup",month,-15,-10)
  return true,"Relacionamento encerrado."
 end
 if not M.likes(a,b) then return false,"Fora de sua preferencia romantica." end
 if (a.partnerId or b.partnerId) and not together then return false,"Um dos dois ja tem parceiro." end
 local ra,rb=S.relation(a,b),S.relation(b,a)
 local compatible=M.likes(b,a)
 if action=="flirt" then
  if not compatible or rb.affinity<15 or rng(1,100)>math.min(95,45+rb.affinity) then return reject(a,b,action,month) end
  add(a,b,10+S.common(a,b));add(b,a,8+S.common(a,b))
  record(a,b,action,month,3,2)
  return true,"Flerte correspondido."
 elseif action=="date" then
  if a.cityId~=b.cityId or a.money<20 then return false,"Requer mesma cidade e 20 creditos." end
  if not compatible or M.attraction(b,a)<15 or rb.affinity<25 then return reject(a,b,action,month) end
  a.money=a.money-20
  add(a,b,14);add(b,a,14)
  record(a,b,action,month,8,6)
  return true,"Encontro bem-sucedido."
 elseif action=="commit" then
  if together then return false,"Ja estao em um relacionamento." end
  if not compatible or math.min(M.attraction(a,b),M.attraction(b,a))<40 or math.min(ra.affinity,rb.affinity)<45 or math.min(ra.trust,rb.trust)<15 then return reject(a,b,action,month) end
  a.partnerId,b.partnerId=b.socialId,a.socialId
  a.romanticStatus,b.romanticStatus="Namorando","Namorando"
  a.relationshipSince,b.relationshipSince=month,month
  record(a,b,action,month,5,5)
  return true,"Namoro iniciado."
 elseif action=="marry" then
  if not together or M.status(a)~="Namorando" or a.money<100 then return false,"Requer namoro e 100 creditos." end
  if not compatible or month-a.relationshipSince<6 or math.min(ra.trust,rb.trust)<40 or math.min(M.attraction(a,b),M.attraction(b,a))<65 then return reject(a,b,action,month) end
  a.money=a.money-100
  a.romanticStatus,b.romanticStatus="Casado","Casado"
  a.marriedMonth,b.marriedMonth=month,month
  record(a,b,action,month,8,8)
  return true,"Casamento celebrado."
 end
 return false,"Acao invalida."
end
function M.tick(npcs,month,rng)
 rng=rng or math.random
 local used={}
 for _,a in ipairs(npcs) do
  if not used[a.socialId] then
   local best,score
   for _,b in ipairs(npcs) do
    if a~=b and not used[b.socialId] and (a.relations[b.socialId] or {}).lastMonth~=month then
     local r=a.relations[b.socialId] or {affinity=0}
     if pair(a,b) or (not a.partnerId and not b.partnerId and M.likes(a,b) and M.likes(b,a) and r.affinity>=25) then
      local value=pair(a,b) and 1000 or r.affinity+M.attraction(a,b)
      if not score or value>score then best,score=b,value end
     end
    end
   end
   if best then
    local b=best
    local r,rb=S.relation(a,b),S.relation(b,a)
    local attraction=math.min(M.attraction(a,b),M.attraction(b,a))
    local action
    if pair(a,b) then
     if math.min(r.affinity,rb.affinity)<-20 then action="breakup"
     elseif M.status(a)=="Namorando" and month-a.relationshipSince>=6 and math.min(r.trust,rb.trust)>=40 and attraction>=65 and a.money>=100 then action="marry"
     elseif a.cityId==b.cityId and a.money>=20 and attraction>=15 then action="date"
     else action="flirt" end
    elseif attraction>=40 and math.min(r.affinity,rb.affinity)>=45 and math.min(r.trust,rb.trust)>=15 then action="commit"
    elseif a.cityId==b.cityId and a.money>=20 and attraction>=15 then action="date"
    else action="flirt" end
    if rng(1,100)<=55 and M.interact(a,b,action,month,rng) then used[a.socialId]=true;used[b.socialId]=true end
   end
  end
 end
end
return M
