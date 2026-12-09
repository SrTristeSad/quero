-- Player-facing business and rental management.
local base=require('world')
local A=require('assets_model')
local M=setmetatable({sectors=A.sectors,properties=A.properties,propertyPrice=A.propertyPrice},{__index=base})
local function init(s) A.init(s); return s end
function M.new() return init(base.new()) end
function M.decode(raw) local s=base.decode(raw); return s and init(s) or nil end
function M.netWorth(s) return base.netWorth(s)+A.extraValue(s) end
function M.resale(s,key)
 local item=M.catalog[key]; if not item then return 0 end
 local c=s.enterprise.company
 return item.resale+(key=='business' and c and (c.level-1)*4000 or 0)
end
local function log(s,msg)
 table.insert(s.log,1,{age=s.age,text=msg})
 if #s.log>70 then table.remove(s.log) end
end
local actions={sector=true,hire=true,fire=true,upgrade=true,advertise=true,buy_property=true,sell_property=true,list_property=true}
local function fail(msg) return false,msg end
function M.available(s,id,arg)
 if not actions[id] then return base.available(s,id,arg) end
 if s.events.pending or not s.alive or s.age<18 or s.actions<1 then return fail('Requer personagem adulto e uma ação livre.') end
 local e=s.enterprise; local c=e.company
 if id=='buy_property' then
  local price=A.propertyPrice(arg,s.location.city,s.location.district)
  if not price or #e.properties>=20 then return fail('Imóvel inválido ou limite de 20 imóveis.') end
  if s.money<price then return fail('Saldo insuficiente.') end
 elseif id=='sell_property' or id=='list_property' then
  if not A.find(s,arg) then return fail('Imóvel não encontrado.') end
 else
  if not c then return fail('Compre uma empresa primeiro.') end
  if id=='sector' then
   if not A.sectors[arg] or c.sector==arg or c.staff>0 or s.money<3000 then return fail('Requer outro setor, nenhum funcionário e R$ 3.000.') end
  elseif id=='hire' then
   if c.staff>=c.level*2 or s.money<2500 then return fail('Limite de funcionários ou saldo insuficiente (R$ 2.500).') end
  elseif id=='fire' then
   if c.staff<1 or s.money<1500 then return fail('Requer funcionário e R$ 1.500 para desligamento.') end
  elseif id=='upgrade' then
   if c.level>=5 or s.money<10000*c.level then return fail('Limite de nível ou saldo insuficiente.') end
  elseif id=='advertise' then
   if c.marketing>=3 or s.money<1000 then return fail('Limite de campanha ou saldo insuficiente.') end
  end
 end
 return true
end
function M.act(s,id,arg)
 local ok,msg=M.available(s,id,arg); if not ok then return ok,msg end
 if not actions[id] then
  local bonus=id=='sell' and arg=='business' and s.enterprise.company and (s.enterprise.company.level-1)*4000 or 0
  local worked,why=base.act(s,id,arg)
  if worked then
   if bonus>0 then s.money=s.money+bonus; log(s,'Valor adicional das melhorias: R$ '..bonus..'.') end
   init(s)
  end
  return worked,why
 end
 local e=s.enterprise; local c=e.company
 if id=='buy_property' then
  local price=A.propertyPrice(arg,s.location.city,s.location.district)
  s.money=s.money-price
  e.properties[#e.properties+1]={id=e.nextId,kind=arg,city=s.location.city,district=s.location.district,price=price,listed=false,occupied=false,lastRent=0}
  e.nextId=e.nextId+1; msg='Imóvel adquirido: '..A.properties[arg].name..'.'
 elseif id=='sell_property' then
  local a,i=A.find(s,arg); s.money=s.money+math.floor(a.price*90/100); table.remove(e.properties,i); msg='Imóvel vendido.'
 elseif id=='list_property' then
  local a=A.find(s,arg); a.listed=not a.listed; if not a.listed then a.occupied=false end
  msg=a.listed and 'Imóvel anunciado para aluguel.' or 'Anúncio retirado.'
 elseif id=='sector' then s.money=s.money-3000; c.sector=arg; msg='Empresa agora atua em '..A.sectors[arg].name..'.'
 elseif id=='hire' then s.money=s.money-2500; c.staff=c.staff+1; msg='Um funcionário foi contratado.'
 elseif id=='fire' then s.money=s.money-1500; c.staff=c.staff-1; msg='Um funcionário foi desligado.'
 elseif id=='upgrade' then s.money=s.money-10000*c.level; c.level=c.level+1; msg='Empresa expandida para nível '..c.level..'.'
 elseif id=='advertise' then s.money=s.money-1000; c.marketing=c.marketing+1; msg='Campanha de divulgação contratada.' end
 s.actions=s.actions-1; log(s,msg); return true,msg
end
function M.advance(s)
 local ok,msg=base.advance(s); if ok then init(s) end
 return ok,msg
end
function M.succeed(s,index)
 local valid=false; for _,i in ipairs(M.heirs(s)) do if i==index then valid=true; break end end
 if not valid then return fail('Escolha um filho vivo após o fim da sua vida.') end
 -- Existing economy layer liquidates standard assets and debts.
 -- Add only the incremental value of expanded assets to avoid double counting.
 s.money=s.money+A.extraValue(s)
 local ok,msg=base.succeed(s,index)
 if ok then s.enterprise=nil; init(s) end
 return ok,msg
end
return M
