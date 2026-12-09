-- City, property and enterprise simulation; shared by all residents.
local M={travelFee=35}
M.homes={
 {id="apartment",name="Apartamento",price=600,upkeep=12},
 {id="house",name="Casa",price=1400,upkeep=20}
}
M.businesses={
 {id="shop",name="Loja de conveniencia",price=650,revenue=95,upkeep=35},
 {id="workshop",name="Oficina de equipamentos",price=1100,revenue=175,upkeep=65}
}
local function lookup(list,id)
 for _,v in ipairs(list) do if v.id==id then return v end end
end
function M.new()
 return {list={
  {id=1,name="Nova Aurora",condition=100,activity=100,ruptures=0},
  {id=2,name="Porto Arcano",condition=100,activity=115,ruptures=0},
  {id=3,name="Vale Cinzento",condition=100,activity=85,ruptures=0}
 },events={}}
end
function M.find(state,id) return lookup(state.list,id) end
function M.init(p)
 p.cityId=p.cityId or 1
 p.homes=p.homes or {}
 p.businesses=p.businesses or {}
end
function M.home(p) return lookup(M.homes,(p.homes or {})[p.cityId]) end
function M.travel(state,p,id)
 M.init(p)
 if not M.find(state,id) or p.cityId==id then return false,"Destino indisponivel." end
 if p.money<M.travelFee then return false,"Creditos insuficientes." end
 p.money=p.money-M.travelFee;p.cityId=id
 return true,"Mudou para "..M.find(state,id).name
end
function M.buyHome(state,p,id)
 M.init(p)
 local home=lookup(M.homes,id)
 if not home or not M.find(state,p.cityId) or p.homes[p.cityId] then return false,"Imovel indisponivel. Venda o atual primeiro." end
 if p.money<home.price then return false,"Creditos insuficientes." end
 p.money=p.money-home.price;p.homes[p.cityId]=id
 return true,"Comprou "..home.name
end
function M.sellHome(state,p)
 local home=M.home(p)
 if not home then return false,"Sem imovel nesta cidade." end
 local city=M.find(state,p.cityId)
 local value=math.floor(home.price*0.65*city.condition/100)
 p.homes[p.cityId]=nil;p.money=p.money+value
 return true,"Venda: +"..value.." creditos."
end
function M.found(state,p,id)
 M.init(p)
 local b=lookup(M.businesses,id)
 if not b or not M.find(state,p.cityId) or p.businesses[p.cityId] then return false,"Negocio indisponivel. Limite de um por cidade." end
 if p.money<b.price or (p.careerXP or 0)<3 then return false,"Requer capital e 3 meses de experiencia profissional." end
 p.money=p.money-b.price;p.businesses[p.cityId]=id
 return true,"Abriu "..b.name
end
function M.close(state,p)
 local b=lookup(M.businesses,(p.businesses or {})[p.cityId])
 if not b then return false,"Sem negocio nesta cidade." end
 local city=M.find(state,p.cityId)
 local value=math.floor(b.price*0.50*city.condition/100)
 p.businesses[p.cityId]=nil;p.money=p.money+value
 return true,"Negocio encerrado: +"..value.." creditos."
end
function M.salaryFactor(state,p)
 local c=M.find(state,p.cityId)
 return c and c.activity/100*(0.5+c.condition/200) or 1
end
function M.cost(state,p)
 local c=M.find(state,p.cityId)
 local home=M.home(p)
 local base=home and 30+home.upkeep or 45
 return math.floor(base+(c and (100-c.condition)*0.2 or 0)+0.5)
end
function M.income(state,p)
 local income=0
 for _,city in ipairs(state.list) do
  local b=lookup(M.businesses,(p.businesses or {})[city.id])
  if b then income=income+math.floor(b.revenue*city.activity/100*city.condition/100)-b.upkeep end
  local h=lookup(M.homes,(p.homes or {})[city.id])
  if h and city.id~=p.cityId then income=income-h.upkeep end
 end
 return income
end
function M.settle(state,p)
 local amount=M.income(state,p)
 if p.money+amount<0 then
  p.debt=(p.debt or 0)-(p.money+amount);p.money=0
 else p.money=p.money+amount end
 return amount
end
function M.tick(state,world)
 for _,c in ipairs(state.list) do c.condition=math.min(100,c.condition+3) end
 for _,event in ipairs(world.history) do
  if event.status=="rupture" and event.closedMonth==world.month and not event.cityApplied then
   local c=M.find(state,event.cityId)
   if c then
    c.condition=math.max(10,c.condition-(5+event.tier*5));c.ruptures=c.ruptures+1
    state.events[#state.events+1]=c.name.." sofreu ruptura rank "..event.rank
    if #state.events>20 then table.remove(state.events,1) end
   end
   event.cityApplied=true
  end
 end
end
function M.auto(state,p)
 M.init(p)
 if p.debt and p.debt>0 then return end
 if not M.home(p) and p.money>=900 then M.buyHome(state,p,"apartment") end
 if not p.businesses[p.cityId] and p.money>=1100 then M.found(state,p,"shop") end
end
return M
