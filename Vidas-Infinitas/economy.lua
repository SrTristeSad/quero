-- Financial simulation; all amounts are integer fictional reais.
local base=require('family')
local places=require('places')
local assetModel=require('assets_model')
local M={jobs=base.jobs,encode=base.encode,heirs=base.heirs}
local catalog={
 house={label='Casa',price=90000,resale=81000,yearly=1800},
 car={label='Carro',price=24000,resale=18000,yearly=2400},
 business={label='Empresa',price=18000,resale=9000,yearly=1200}
}
M.catalog=catalog
local function log(s,msg)
 table.insert(s.log,1,{age=s.age,text=msg})
 if #s.log>70 then table.remove(s.log) end
end
local function init(s)
 if not s.economy then s.economy={assets={},debt=0,retired=false,yearsWorked=0,lastIncome=0,lastCost=0,lastInterest=0,lastBusiness=0} end
 return s
end
function M.new() return init(base.new()) end
function M.decode(raw) local s=base.decode(raw); if s then return init(s) end end
function M.netWorth(s)
 local value=s.money-s.economy.debt
 for key,a in pairs(catalog) do if s.economy.assets[key] then value=value+a.resale end end
 return value
end
function M.dependents(s)
 local count=0
 for _,n in ipairs(s.npcs) do
  if n.alive and n.age<18 then
   for _,id in ipairs(n.parents or {}) do if id==s.uid then count=count+1; break end end
  end
 end
 return count
end
local function charge(s,amount)
 local paid=math.min(s.money,amount)
 s.money=s.money-paid
 s.economy.debt=s.economy.debt+amount-paid
end
local function fail(msg) return false,msg end
local financial={buy=true,sell=true,loan=true,repay=true,retire=true}
function M.available(s,id,arg)
 local e=s.economy
 if not financial[id] then
  if e.retired and (id=='job' or id=='side') then return fail('Você já se aposentou.') end
  return base.available(s,id,arg)
 end
 if not s.alive or s.actions<1 then return fail('É necessária uma ação disponível.') end
 if s.age<18 then return fail('Disponível a partir dos 18 anos.') end
 if id=='buy' or id=='sell' then
  local a=catalog[arg]; if not a then return fail('Bem inválido.') end
  if id=='buy' then
   if e.assets[arg] then return fail('Você já possui este bem.') end
   if s.money<a.price then return fail('Saldo insuficiente.') end
  elseif not e.assets[arg] then return fail('Você não possui este bem.') end
 elseif id=='loan' then
  if s.job==0 and not e.retired then return fail('É necessário ter renda regular.') end
  if e.debt>15000 then return fail('Limite de crédito de R$ 20.000.') end
 elseif id=='repay' then
  if e.debt<=0 or s.money<=0 then return fail('É necessária dívida e saldo positivo.') end
 elseif id=='retire' then
  if e.retired or s.age<65 or e.yearsWorked<10 then return fail('Requer 65 anos e 10 anos de trabalho registrados.') end
 end
 return true
end
function M.act(s,id,arg)
 local ok,msg=M.available(s,id,arg); if not ok then return false,msg end
 if not financial[id] then return base.act(s,id,arg) end
 local e=s.economy
 if id=='buy' then
  local a=catalog[arg]; s.money=s.money-a.price; e.assets[arg]=true; msg='Você comprou: '..a.label..'.'
 elseif id=='sell' then
  local a=catalog[arg]; s.money=s.money+a.resale; e.assets[arg]=nil; msg='Você vendeu: '..a.label..'.'
 elseif id=='loan' then s.money=s.money+5000; e.debt=e.debt+5000; msg='Empréstimo de R$ 5.000 contratado.'
 elseif id=='repay' then
  local amount=math.min(5000,e.debt,s.money); s.money=s.money-amount; e.debt=e.debt-amount; msg='Você amortizou R$ '..amount..' da dívida.'
 elseif id=='retire' then e.retired=true; s.job=0; msg='Você se aposentou. Benefício anual de R$ 18.000.' end
 s.actions=s.actions-1; log(s,msg); return true,msg
end
function M.advance(s)
 local e=s.economy
 local employed=s.job>0 and not e.retired
 local salary=employed and require('sim').monthlyPay(s)*12 or 0
 local ok,msg=base.advance(s); if not ok then return ok,msg end
 if employed then e.yearsWorked=e.yearsWorked+1 end
 -- The original simulation already charges 65% of salaries, or up to 1200 without work.
 local pension=e.retired and 18000 or 0
 if pension>0 then s.money=s.money+pension; log(s,'Aposentadoria: R$ '..pension..'.') end
 local business=0
 if e.assets.business then
  business=s.enterprise and s.enterprise.company and assetModel.companyYear(s) or math.random(-3000,9000)
  if business>=0 then s.money=s.money+business else charge(s,-business) end
  log(s,'Resultado anual da empresa: R$ '..business..'.')
 end
 local maintenance=0
 for key,a in pairs(catalog) do if e.assets[key] then maintenance=maintenance+a.yearly end end
 local rent,rentalCost=0,0
 if s.enterprise then rent,rentalCost=assetModel.rentalYear(s); s.money=s.money+rent; if rent>0 or rentalCost>0 then log(s,'Aluguéis: R$ '..rent..' | manutenção dos imóveis: R$ '..rentalCost..'.') end end
 local family=places.expense(s,M.dependents(s)*1200)
 local interest=math.floor(e.debt*8/100)
 e.debt=e.debt+interest
 charge(s,maintenance+family+rentalCost)
 e.lastIncome=salary+pension+math.max(0,business)+rent
 e.lastCost=maintenance+family+math.max(0,-business)+rentalCost
 e.lastInterest=interest; e.lastBusiness=business
 if e.lastCost>0 or interest>0 then log(s,'Custos adicionais: R$ '..e.lastCost..' | juros: R$ '..interest..'.') end
 if e.debt>0 and s.money==0 then s.happy=math.max(0,s.happy-4) end
 return true
end
function M.succeed(s,index)
 local valid=false
 for _,i in ipairs(M.heirs(s)) do if i==index then valid=true; break end end
 if not valid then return false,'Escolha um filho vivo após o fim da sua vida.' end
 -- Liquidate assets and pay debts before distributing the estate.
 -- Uncovered debts are not transferred to the heir.
 s.money=math.max(0,M.netWorth(s))
 local ok,msg=base.succeed(s,index)
 if ok then s.economy=nil; init(s) end
 return ok,msg
end
return M
