-- Shared civilian and awakened economy. All values are prototype balance.
local P=require("src.progression")
local E=require("src.equipment")
local M={livingCost=45}
M.jobs={
 {id="assistant",name="Auxiliar",salary=80,experience=0},
 {id="technician",name="Tecnico",salary=130,experience=3},
 {id="merchant",name="Comerciante",salary=180,experience=6},
 {id="appraiser",name="Avaliador de materiais",salary=220,experience=4,awakened=true},
 {id="artisan",name="Artifice profissional",salary=260,experience=6,class="Artifice"},
 {id="medic",name="Curandeiro profissional",salary=260,experience=6,class="Curandeiro"}
}
function M.job(id)
 for _,j in ipairs(M.jobs) do if j.id==id then return j end end
end
function M.init(p)
 if p.job==nil then p.job="assistant" end
 p.careerXP=p.careerXP or 0
 p.debt=p.debt or 0
end
function M.eligible(p,j)
 return j and (p.careerXP or 0)>=j.experience and (not j.awakened or p.awakened) and (not j.class or p.class==j.class)
end
function M.apply(p,id)
 M.init(p)
 local j=M.job(id)
 if not M.eligible(p,j) then return false,"Requisitos profissionais insuficientes." end
 p.job=id
 return true,"Emprego: "..j.name
end
function M.work(p,factor)
 M.init(p)
 local j=M.job(p.job)
 if not M.eligible(p,j) then return false,"Escolha um emprego disponivel." end
 if not P.act(p,"work") then return false,"Trabalho indisponivel." end
 local salary=math.max(1,math.floor(j.salary*(factor or 1)+0.5))
 p.money=p.money-80+salary
 p.careerXP=p.careerXP+1
 return true,"Salario: "..salary.." creditos."
end
function M.bestJob(p)
 M.init(p)
 local best=M.job(p.job)
 for _,j in ipairs(M.jobs) do
  if M.eligible(p,j) and (not best or j.salary>best.salary) then best=j end
 end
 if best then p.job=best.id end
end
function M.settle(p,cost)
 M.init(p)
 cost=cost or M.livingCost
 local paid=math.min(p.money,cost)
 p.money=p.money-paid
 p.debt=p.debt+cost-paid
 local repayment=math.min(p.money,p.debt)
 p.money=p.money-repayment;p.debt=p.debt-repayment
 return paid,repayment
end
function M.new()
 local market={month=0,goods={}}
 for _,m in ipairs(E.materials) do
  market.goods[m.name]={base=m.price,stock=12,price=m.price}
 end
 return market
end
local function reprice(g)
 local factor=math.max(0.55,math.min(2.5,1+(12-g.stock)*0.045))
 g.price=math.max(1,math.floor(g.base*factor+0.5))
end
function M.quote(market,name,buy)
 local g=market.goods[name]
 if not g then return nil end
 return buy and math.ceil(g.price*1.25) or g.price
end
local function quantity(n)
 return type(n)=="number" and n>=1 and n<math.huge and n%1==0
end
function M.sell(market,p,name,n)
 local g=market.goods[name]
 if not g or not quantity(n) or (p.inventory or {})[name]==nil or p.inventory[name]<n then return false,"Material insuficiente." end
 local value=g.price*n
 p.inventory[name]=p.inventory[name]-n;p.money=p.money+value
 g.stock=g.stock+n;reprice(g)
 return true,"Venda: +"..value.." creditos."
end
function M.buy(market,p,name,n)
 local g=market.goods[name]
 if not g or not quantity(n) or g.stock<n then return false,"Estoque insuficiente." end
 local value=M.quote(market,name,true)*n
 if p.money<value then return false,"Creditos insuficientes." end
 p.money=p.money-value;p.inventory=p.inventory or {}
 p.inventory[name]=(p.inventory[name] or 0)+n
 g.stock=g.stock-n;reprice(g)
 return true,"Compra: -"..value.." creditos."
end
function M.tick(market,rng)
 market.month=market.month+1
 rng=rng or math.random
 for _,m in ipairs(E.materials) do
  local g=market.goods[m.name]
  -- External civilian demand and deliveries; actual trades also change stock.
  g.stock=math.max(0,math.min(100,g.stock+rng(0,3)-rng(1,4)))
  reprice(g)
 end
end
function M.tradeNPC(market,p)
 for _,m in ipairs(E.materials) do
  local n=(p.inventory or {})[m.name] or 0
  if n>4 then M.sell(market,p,m.name,n-4) end
 end
end
return M
