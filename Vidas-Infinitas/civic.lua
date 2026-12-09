-- Shared regional world state and personal reputation. Legal outcomes are fictional.
local base=require('npc_life')
local P=require('places')
local Market=require('market')
local M=setmetatable({},{__index=base})
local function log(s,msg) table.insert(s.log,1,{age=s.age,text=msg}); if #s.log>70 then table.remove(s.log) end end
local function init(s)
 if not s.civic then
  s.civic={regions={},reputation=50,violations=0,reports=0,paidFines=0,history={}}
 end
 for i=1,#P.cities do if not s.civic.regions[i] then s.civic.regions[i]=Market.new() end end
 for _,n in ipairs(s.npcs) do
  local id=n.location.city; local r=s.civic.regions[id]
  n.market={city=id,wage=r.wage,prices=r.prices,employment=r.employment,safety=r.safety}
 end
 return s
end
function M.new() return init(base.new()) end
function M.decode(raw) local s=base.decode(raw); if s then return init(s) end end
function M.region(s,id) return P.region(s,id) end
function M.available(s,id,arg)
 if id~='volunteer' then return base.available(s,id,arg) end
 if not s.alive or s.events.pending or s.actions<1 or s.age<12 then return false,'Ação comunitária a partir de 12 anos, com uma ação livre.' end
 return true
end
function M.act(s,id,arg)
 if id~='volunteer' then local ok,msg=base.act(s,id,arg); if ok then init(s) end; return ok,msg end
 local ok,msg=M.available(s,id,arg); if not ok then return ok,msg end
 s.actions=s.actions-1; s.civic.reputation=math.min(100,s.civic.reputation+5)
 s.happy=math.min(100,s.happy+3); msg='Você contribuiu para a comunidade.'; log(s,msg); return true,msg
end
function M.advance(s)
 if not s.alive or s.events.pending then return base.advance(s) end
 init(s)
 for i,r in ipairs(s.civic.regions) do Market.step(r,math.random(100)) end
 init(s)
 local id=s.location.city; local r=s.civic.regions[id]
 local ok,msg=base.advance(s); if not ok then return ok,msg end
 init(s)
 table.insert(s.civic.history,1,{year=s.social.year,city=id,cycle=r.cycle,inflation=r.inflation})
 if #s.civic.history>20 then table.remove(s.civic.history) end
 if r.cycle~='Estável' then log(s,P.cities[id].name..': '..r.cycle..' afetou a economia e os serviços locais.') end
 return true,msg
end
function M.succeed(s,i)
 local ok,msg=base.succeed(s,i); if not ok then return ok,msg end
 -- Regional history belongs to the world; individual reputation does not transfer.
 s.civic.reputation=50; s.civic.violations=0; s.civic.reports=0; s.civic.paidFines=0
 init(s); return true,msg
end
return M
