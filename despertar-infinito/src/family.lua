-- Family simulation. IDs are stable; minors are separate from adult NPCs.
local P=require("src.progression")
local A=require("src.awakening")
local S=require("src.social")
local R=require("src.romance")
local M={fee=150,adoptionFee=100,childCost=15,maxChildren=3}
function M.new(nextId)
 return {nextId=nextId or 1,minors={},pending={},archive={}}
end
function M.init(p)
 p.parentIds=p.parentIds or {}
 p.childIds=p.childIds or {}
end
local function byId(people,id)
 for _,p in ipairs(people) do if p.socialId==id then return p end end
end
function M.find(state,people,id)
 return byId(people,id) or byId(state.minors,id) or byId(state.archive or {},id)
end
local function has(list,id)
 for _,v in ipairs(list) do if v==id then return true end end
 return false
end
function M.related(a,b)
 if has(a.parentIds or {},b.socialId) or has(b.parentIds or {},a.socialId) then return true end
 for _,id in ipairs(a.parentIds or {}) do if has(b.parentIds or {},id) then return true end end
 return false
end
function M.plan(state,a,b,kind,month,rng)
 rng=rng or math.random
 if kind~="birth" and kind~="adoption" then return false,"Plano invalido." end
 if not a or not b or a==b or a.age<18 or b.age<18 or a.partnerId~=b.socialId or b.partnerId~=a.socialId or R.status(a)~="Casado" or R.status(b)~="Casado" or a.cityId~=b.cityId then
  return false,"Requer casal adulto casado na mesma cidade."
 end
 if M.related(a,b) then return false,"Vinculo familiar incompativel." end
 M.init(a);M.init(b)
 if #a.childIds>=M.maxChildren or #b.childIds>=M.maxChildren then return false,"Limite familiar do prototipo." end
 for _,plan in ipairs(state.pending) do
  if has(plan.parents,a.socialId) or has(plan.parents,b.socialId) then return false,"Ja existe um plano familiar." end
 end
 if month-(a.lastChildMonth or -100)<24 or month-(b.lastChildMonth or -100)<24 then return false,"Aguarde 24 meses desde a ultima chegada." end
 local ra,rb=S.relation(a,b),S.relation(b,a)
 if math.min(ra.trust,rb.trust)<40 or math.min(ra.affinity,rb.affinity)<50 then return false,"O casal ainda nao esta preparado." end
 local fee=kind=="birth" and M.fee or M.adoptionFee
 if a.money<fee then return false,"Creditos insuficientes." end
 if rng(1,100)>math.min(95,50+math.floor(rb.trust/2)) then return false,b.name.." preferiu esperar." end
 a.money=a.money-fee
 state.pending[#state.pending+1]={parents={a.socialId,b.socialId},kind=kind,due=month+(kind=="birth" and 9 or 3)}
 return true,kind=="birth" and "Plano familiar iniciado: 9 meses." or "Processo de adocao iniciado: 3 meses."
end
local function genetics(a,b,kind,rng)
 local out={}
 if kind=="birth" then
  local donor=rng(1,2)==1 and a or b
  local affinity=donor.affinity or (donor.genetics or {}).affinity
  if affinity and rng(1,100)<=70 then out.affinity=affinity end
  local potential=math.max(a.talentFactor or 1,b.talentFactor or 1,(a.genetics or {}).factor or 1,(b.genetics or {}).factor or 1)
  if potential>1 and rng(1,100)<=55 then out.factor=potential end
 end
 out.affinity=out.affinity or A.affinities[rng(1,#A.affinities)]
 out.factor=out.factor or A.talents[rng(1,100)<=80 and 1 or 2].factor
 return out
end
local function create(state,a,b,plan,month,rng)
 local id=state.nextId;state.nextId=id+1
 local age=plan.kind=="adoption" and 3 or 0
 local child=P.new("Filho "..id,{civilian=true})
 child.baseAge=0;child.months=age*12;child.age=age
 child.cityId=a.cityId;child.genetics=genetics(a,b,plan.kind,rng)
 child.education=0;child.birthMonth=month-age*12
 S.init(child,id,rng);M.init(child)
 R.init(child,R.genders[rng(1,#R.genders)],nil)
 child.parentIds={a.socialId,b.socialId};child.origin=plan.kind
 child.ancestorIds={a.socialId,b.socialId}
 for _,parent in ipairs({a,b}) do for _,id in ipairs(parent.ancestorIds or {}) do if not has(child.ancestorIds,id) then child.ancestorIds[#child.ancestorIds+1]=id end end end
 M.init(a);M.init(b)
 a.childIds[#a.childIds+1]=id;b.childIds[#b.childIds+1]=id
 a.lastChildMonth=month;b.lastChildMonth=month
 state.minors[#state.minors+1]=child
 return child
end
function M.cost(state,p)
 local cost=0
 for _,child in ipairs(state.minors) do if has(child.parentIds,p.socialId) then cost=cost+M.childCost end end
 return cost
end
function M.tick(state,people,month,rng)
 rng=rng or math.random
 local grown,events={},{}
 for i=#state.minors,1,-1 do
  local child=state.minors[i]
  child.months=child.months+1
  child.age=math.floor(child.months/12)
  local guardian=byId(people,child.parentIds[1]) or byId(people,child.parentIds[2])
  if guardian then child.cityId=guardian.cityId end
  if child.age>=6 and child.age<18 then child.education=child.education+1 end
  if child.age>=18 then
   R.init(child,child.gender,R.preferences[rng(1,#R.preferences)])
   table.remove(state.minors,i);grown[#grown+1]=child
   events[#events+1]=child.name.." chegou a idade adulta."
  end
 end
 for i=#state.pending,1,-1 do
  local plan=state.pending[i]
  if plan.due<=month then
   local a,b=byId(people,plan.parents[1]),byId(people,plan.parents[2])
   if a and b then
    local child=create(state,a,b,plan,month,rng)
    events[#events+1]=child.name.." chegou a familia de "..a.name.." e "..b.name.."."
   end
   table.remove(state.pending,i)
  end
 end
 return grown,events
end
function M.auto(state,npcs,month,rng)
 if #npcs+#state.minors+#state.pending>=48 then return end
 rng=rng or math.random
 for _,a in ipairs(npcs) do
  local b=byId(npcs,a.partnerId)
  if #npcs+#state.minors+#state.pending>=48 then break end
  if b and a.socialId<b.socialId and rng(1,100)<=12 then M.plan(state,a,b,"birth",month,rng) end
 end
end
return M
