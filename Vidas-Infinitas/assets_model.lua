-- Pure calculations and annual settlement for the expanded asset model.
local P=require('places')
local M={}
M.sectors={
 {name='Comércio',revenue=20000,staffRevenue=19000,expense=8000},
 {name='Serviços',revenue=24000,staffRevenue=22000,expense=10000},
 {name='Tecnologia',revenue=30000,staffRevenue=26000,expense=15000}
}
M.properties={
 {name='Apartamento',price=65000,rent=7200,maintenance=1200},
 {name='Casa de aluguel',price=100000,rent=10800,maintenance=1800},
 {name='Loja comercial',price=145000,rent=15600,maintenance=2800}
}
function M.company(location)
 return {sector=1,staff=0,level=1,marketing=0,city=location.city,years=0,lastRevenue=0,lastExpense=0,lastProfit=0}
end
function M.init(s)
 if not s.enterprise then s.enterprise={company=false,properties={},nextId=1,lastRent=0,lastPropertyCost=0} end
 local e=s.enterprise
 if s.economy.assets.business and not e.company then e.company=M.company(s.location or {city=1}) end
 if not s.economy.assets.business then e.company=false end
 return e
end
function M.propertyPrice(kind,city,district)
 local a=M.properties[kind]; local c=P.cities[city]; local d=P.districts[district]
 if not a or not c or not d then return nil end
 return math.floor(a.price*c.cost*d.cost/10000)
end
function M.extraValue(s)
 local e=s.enterprise; if not e then return 0 end
 local total=0
 for _,a in ipairs(e.properties) do total=total+math.floor(a.price*90/100) end
 if e.company then total=total+(e.company.level-1)*4000 end
 return total
end
function M.find(s,id)
 for i,a in ipairs(s.enterprise.properties) do if a.id==id then return a,i end end
end
function M.companyYear(s)
 local c=s.enterprise.company; local a=M.sectors[c.sector]
 local city=P.cities[c.city]
 local region=P.region(s,c.city)
 local demand=math.max(25,math.random(65,125)+c.marketing*5+region.employment)
 local skill=s.career and s.career.skills.business or 0
 local gross=math.floor((a.revenue+c.staff*a.staffRevenue+(c.level-1)*8000)*(demand+math.floor(skill/10))*city.salary/10000)
 local expense=math.floor((a.expense+c.staff*14400+(c.level-1)*1800)*city.cost*region.prices/10000)+c.marketing*500
 c.lastRevenue=gross; c.lastExpense=expense; c.lastProfit=gross-expense
 c.years=c.years+1; c.marketing=math.max(0,c.marketing-1)
 return c.lastProfit
end
function M.rentalYear(s)
 local income,expense=0,0
 for _,a in ipairs(s.enterprise.properties) do
  local d=M.properties[a.kind]; local city=P.cities[a.city]; local district=P.districts[a.district]
  local rent=math.floor(d.rent*city.cost*district.cost/10000)
  a.occupied=a.listed and math.random(100)<=85 or false
  a.lastRent=a.occupied and rent or 0
  income=income+a.lastRent
  expense=expense+math.floor(d.maintenance*city.cost*district.cost/10000)
 end
 s.enterprise.lastRent=income; s.enterprise.lastPropertyCost=expense
 return income,expense
end
return M
