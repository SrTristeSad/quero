-- Shared contract board; all state is plain serializable data.
local D=require("src.portals")
local E=require("src.equipment")
local P=require("src.progression")
local Rep=require("src.reputation")
local M={maxOpen=18,maxHistory=80}
function M.new() return {nextId=1,list={},history={},completed=0,failed=0} end
local function add(s,c)
 c.id=s.nextId;s.nextId=s.nextId+1;c.status="open"
 s.list[#s.list+1]=c;return c
end
function M.active(s,p)
 for _,c in ipairs(s.list) do if c.status=="accepted" and c.ownerId==p.socialId then return c end end
end
function M.find(s,id)
 for _,c in ipairs(s.list) do if c.id==id then return c end end
end
local function has(s,city,kind,portal)
 for _,c in ipairs(s.list) do if c.cityId==city and c.kind==kind and (not portal or c.portalId==portal) then return true end end
end
function M.refresh(s,cities,world,rng)
 rng=rng or math.random
 for _,city in ipairs(cities.list) do
  if #s.list<M.maxOpen and not has(s,city.id,"service") then
   add(s,{cityId=city.id,kind="service",title=city.condition<70 and "Auxilio na reconstrucao" or "Servico comunitario",issuer="Prefeitura / moradores",reward=65,career=1,repair=city.condition<70 and 3 or 0,expires=world.month+3})
  end
  if #s.list<M.maxOpen and not has(s,city.id,"materials") then
   local mat=E.materials[rng(1,#E.materials)]
   local count=rng(2,4)
   add(s,{cityId=city.id,kind="materials",title="Entrega de "..mat.name,issuer="Oficina local",material=mat.name,count=count,reward=math.ceil(mat.price*count*1.65),career=1,expires=world.month+4})
  end
 end
 for _,d in ipairs(world.open) do
  if #s.list<M.maxOpen and d.cityId and not has(s,d.cityId,"portal",d.id) then
   add(s,{cityId=d.cityId,kind="portal",title="Fechar portal #"..d.id,issuer="Associacao / guildas",portalId=d.id,rank=d.rank,reward=45*d.tier,xp=15*d.tier,expires=d.expires})
  end
 end
end
local function finish(s,c,status,month)
 for i,v in ipairs(s.list) do if v==c then table.remove(s.list,i);break end end
 c.status=status;c.closedMonth=month;s.history[#s.history+1]=c
 if #s.history>M.maxHistory then table.remove(s.history,1) end
 if status=="completed" then s.completed=s.completed+1 elseif status~="cancelled" then s.failed=s.failed+1 end
end
function M.eligible(s,p,c,world)
 if not c or c.status~="open" or M.find(s,c.id)~=c or world.month>=c.expires then return false,"Contrato indisponivel." end
 if p.dead or p.fatalCause or p.age<18 or p.cityId~=c.cityId then return false,"Requer adulto na cidade do contrato." end
 if M.active(s,p) then return false,"Conclua ou abandone o contrato atual." end
 if c.kind=="portal" then return D.allowed(p,D.find(world,c.portalId)) end
 return true
end
function M.accept(s,p,c,world)
 local ok,msg=M.eligible(s,p,c,world)
 if not ok then return false,msg end
 c.ownerId=p.socialId;c.status="accepted";c.acceptedMonth=world.month
 return true,"Contrato aceito: "..c.title
end
local function reward(s,p,c,world)
 p.money=p.money+c.reward
 if c.career then p.careerXP=(p.careerXP or 0)+c.career end
 if c.xp then P.gain(p,c.xp) end
 Rep.contract(p,c)
 finish(s,c,"completed",world.month)
 return true,"Contrato concluido: "..c.title.." | +"..c.reward.." cr."
end
function M.deliver(s,p,world,city)
 local c=M.active(s,p)
 if not c or p.dead or p.fatalCause or p.age<18 or world.month>=c.expires or c.cityId~=p.cityId or city.id~=c.cityId then return false,"Contrato local indisponivel." end
 if c.kind=="portal" then return false,"Conclua a expedicao indicada." end
 if c.kind=="materials" then
  if ((p.inventory or {})[c.material] or 0)<c.count then return false,"Materiais insuficientes." end
  p.inventory[c.material]=p.inventory[c.material]-c.count
 elseif c.kind=="service" then city.condition=math.min(100,city.condition+(c.repair or 0))
 else return false,"Tipo invalido." end
 return reward(s,p,c,world)
end
function M.abandon(s,p,world)
 local c=M.active(s,p)
 if not c then return false,"Sem contrato ativo." end
 Rep.failure(p,c)
 finish(s,c,"cancelled",world.month);return true,"Contrato abandonado."
end
function M.onClear(s,world,people,portalId)
 local cleared
 for _,d in ipairs(world.history) do if d.id==portalId and d.status=="cleared" then cleared=d;break end end
 if not cleared then return end
 for i=#s.list,1,-1 do
  local c=s.list[i]
  if c.kind=="portal" and c.portalId==portalId then
   local owner
   if c.status=="accepted" and cleared.closedMonth<c.expires then
    for _,p in ipairs(people) do
     if p.socialId==c.ownerId and not p.dead and not p.fatalCause then
      for _,id in ipairs(cleared.participantIds or {}) do if id==p.socialId then owner=p;break end end
     end
    end
   end
   if owner then local _,msg=reward(s,owner,c,world);return owner,msg end
   finish(s,c,"unavailable",world.month)
  end
 end
end
function M.tick(s,world,people)
 local live={}
 for _,p in ipairs(people) do if not p.dead and not p.fatalCause then live[p.socialId]=p end end
 for i=#s.list,1,-1 do
  local c=s.list[i]
  if c.status=="accepted" and not live[c.ownerId] then finish(s,c,"unavailable",world.month)
  elseif c.expires<=world.month then
   if c.status=="accepted" and live[c.ownerId] then Rep.failure(live[c.ownerId],c) end
   finish(s,c,"expired",world.month)
  elseif c.kind=="portal" and not D.find(world,c.portalId) then finish(s,c,"unavailable",world.month) end
 end
end
function M.autoAccept(s,p,world,rng)
 rng=rng or math.random
 if M.active(s,p) or rng(1,100)>18 then return end
 for _,c in ipairs(s.list) do
  if M.eligible(s,p,c,world) and (c.kind~="materials" or ((p.inventory or {})[c.material] or 0)>=c.count) then
   M.accept(s,p,c,world);return c
  end
 end
end
return M
