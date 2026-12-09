local C={}
local E=require("economy")
C.homes={
 {name="Quitinete",district="Vila Nova",price=12000,rent=100,upkeep=35,rooms=1},
 {name="Apartamento",district="Centro",price=36000,rent=220,upkeep=75,rooms=2},
 {name="Casa familiar",district="Jardim Verde",price=60000,rent=350,upkeep=120,rooms=3},
 {name="Casa de luxo",district="Mirante",price=140000,rent=700,upkeep=250,rooms=5}
}
C.places={
 {name="Praça",district="Vila Nova",cost=0,relation="Vizinho(a)"},
 {name="Café",district="Centro",cost=25,relation="Conhecido(a)"},
 {name="Academia",district="Jardim Verde",cost=40,relation="Conhecido(a)"},
 {name="Bar",district="Centro",cost=50,relation="Conhecido(a)"},
 {name="Clube social",district="Mirante",cost=90,relation="Conhecido(a)"}
}
function C.resetPlayer(s)
 s.city={home=1,owned={false,false,false,false},visits=0,lastPlace=0}
end
function C.init(s)
 C.resetPlayer(s)
 for i,n in ipairs(s.people) do n.district=i<=2 and "Vila Nova" or "Centro";n.place=0 end
end
function C.housingCost(s)
 local i=s.city.home;local h=C.homes[i]
 return s.city.owned[i] and h.upkeep or h.rent
end
function C.cost(s) return 100+C.housingCost(s) end
function C.assets(s)
 local value=0
 for i,h in ipairs(C.homes) do if s.city.owned[i] then value=value+h.price end end
 return value
end
function C.act(s,id,i,log)
 if id~="move" and id~="buyhome" and id~="sellhome" then return nil end
 local h=C.homes[i]
 if not h then return false,"Imóvel inválido." end
 if s.energy<=0 then return false,"Avance a semana." end
 if id=="move" then
  if s.city.home==i then return false,"Você já mora neste imóvel." end
  local fee=s.city.owned[i] and 0 or 100
  if s.money<fee then return false,"Mudança exige R$ 100." end
  if fee>0 then E.charge(s,"Mudança",fee) end
  s.city.home=i;log(s,"Você se mudou para "..h.district..".")
 elseif id=="buyhome" then
  if s.city.owned[i] then return false,"Você já possui este imóvel." end
  if s.money<h.price then return false,"Saldo insuficiente para comprar." end
  E.charge(s,"Compra de "..h.name,h.price);s.city.owned[i]=true
  log(s,"Você comprou "..h.name.." em "..h.district..".")
 else
  if not s.city.owned[i] then return false,"Este imóvel não pertence a você." end
  if s.city.home==i then return false,"Mude de residência antes de vender." end
  s.city.owned[i]=false;E.credit(s,"Venda de "..h.name,math.floor(h.price*.9))
  log(s,"Você vendeu "..h.name..".")
 end
 s.energy=s.energy-1;return true
end
return C
