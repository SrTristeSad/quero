-- Location extension. All balances remain in fictional reais across countries.
local base=require('events')
local P=require('places')
local M=setmetatable({cities=P.cities,districts=P.districts},{__index=base})
local function log(s,msg)
 table.insert(s.log,1,{age=s.age,text=msg})
 if #s.log>70 then table.remove(s.log) end
end
local function cloneLocation(l) return {city=l.city,district=l.district} end
local function init(s)
 if not s.location then s.location={city=1,district=2} end
 s.locationHistory=s.locationHistory or {}
 for _,n in ipairs(s.npcs) do if not n.location then n.location=cloneLocation(s.location) end end
 return s
end
function M.new() return init(base.new()) end
function M.decode(raw) local s=base.decode(raw); return s and init(s) or nil end
function M.city(s) return P.city(s) end
function M.district(s) return P.district(s) end
function M.localSalary(s,id) return P.salary(s,M.jobs[id].pay) end
function M.localCost(s,amount) return P.expense(s,amount) end
function M.movePrice(s,id,district)
 local city,area=P.cities[id],P.districts[district]
 if not city or not area then return nil end
 return (id~=s.location.city and city.move or 0)+area.move
end
local function dependent(n,s)
 if n.uid==s.mate then return true end
 if n.age>=18 then return false end
 for _,id in ipairs(n.parents or {}) do if id==s.uid then return true end end
 return false
end
function M.available(s,id,arg)
 if id~='move' then return base.available(s,id,arg) end
 if s.events.pending or not s.alive or s.actions<1 or s.age<18 then return false,'Mudança disponível para adultos com uma ação livre.' end
 if type(arg)~='table' then return false,'Destino inválido.' end
 local cost=M.movePrice(s,arg.city,arg.district)
 if not cost then return false,'Destino inválido.' end
 if arg.city==s.location.city and arg.district==s.location.district then return false,'Você já mora nesse local.' end
 if s.economy.assets.house then return false,'Venda sua casa antes de mudar.' end
 if s.money<cost then return false,'Saldo insuficiente para a mudança.' end
 return true
end
function M.act(s,id,arg)
 local ok,msg=M.available(s,id,arg); if not ok then return ok,msg end
 if id~='move' then
  local worked,why=base.act(s,id,arg); if worked then init(s) end
  return worked,why
 end
 local cost=M.movePrice(s,arg.city,arg.district)
 local old=cloneLocation(s.location)
 local changingCity=old.city~=arg.city
 s.money=s.money-cost; s.actions=s.actions-1
 s.location={city=arg.city,district=arg.district}
 table.insert(s.locationHistory,1,{city=old.city,district=old.district,age=s.age})
 if #s.locationHistory>20 then table.remove(s.locationHistory) end
 for _,n in ipairs(s.npcs) do if n.alive and dependent(n,s) then n.location=cloneLocation(s.location) end end
 if changingCity and s.job>0 then
  s.job=0; s.career.rank=1; s.career.tenure=0; s.career.performance=50
  log(s,'Você deixou o emprego anterior e precisará procurar uma vaga na nova cidade.')
 end
 msg='Você se mudou para '..P.city(s).name..' ('..P.city(s).country..'), bairro '..P.district(s).name..'.'
 log(s,msg); return true,msg
end
function M.advance(s)
 local ok,msg=base.advance(s); if not ok then return ok,msg end
 init(s)
 -- New NPCs inherit the location of their first known parent.
 local index={[s.uid]=s}
 for _,n in ipairs(s.npcs) do index[n.uid]=n end
 for _,n in ipairs(s.npcs) do
  if n.alive and n.age==0 then
   local parent=index[(n.parents or {})[1]]
   if parent and parent.location then n.location=cloneLocation(parent.location) end
  end
 end
 return true,msg
end
function M.succeed(s,index)
 local heir=s.npcs[index]; local old=cloneLocation(s.location)
 local nextLocation=heir and heir.location and cloneLocation(heir.location)
 local ok,msg=base.succeed(s,index); if not ok then return ok,msg end
 s.location=nextLocation or old; s.npcs[index].location=old; s.locationHistory={}
 init(s); return true,msg
end
return M
