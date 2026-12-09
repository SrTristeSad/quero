-- Fictional regions, not real-world economic statistics.
local M={}
M.cities={
 {name='Vila Aurora',country='Brasil',salary=100,cost=100,jobs=0,move=800,focus='Serviços'},
 {name='Porto das Flores',country='Brasil',salary=115,cost=110,jobs=5,move=1800,focus='Comércio'},
 {name='Nova Horizonte',country='Brasil',salary=135,cost=140,jobs=10,move=3000,focus='Tecnologia'},
 {name='Serra Verde',country='Brasil',salary=85,cost=75,jobs=-8,move=1200,focus='Produção rural'},
 {name='Vale do Sol',country='Portugal',salary=155,cost=160,jobs=3,move=10000,focus='Serviços e turismo'},
 {name='Puerto Claro',country='Uruguai',salary=110,cost=105,jobs=-2,move=7000,focus='Comércio'}
}
M.districts={
 {name='Periferia',cost=75,move=300},
 {name='Residencial',cost=100,move=700},
 {name='Centro',cost=125,move=1500}
}
function M.city(s) return M.cities[s.location and s.location.city or 1] or M.cities[1] end
function M.district(s) return M.districts[s.location and s.location.district or 2] or M.districts[2] end
local neutral={wage=100,prices=100,employment=0,safety=75,cycle='Estável',inflation=0}
function M.region(s,id)
 id=id or (s.location and s.location.city or 1)
 if s.civic and s.civic.regions then return s.civic.regions[id] or neutral end
 if s.market and s.market.city==id then return s.market end
 return neutral
end
function M.costIndex(s) return math.floor(M.city(s).cost*M.district(s).cost*M.region(s).prices/100) end
function M.salary(s,amount) return math.floor(amount*M.city(s).salary*M.region(s).wage/10000) end
function M.expense(s,amount) return math.floor(amount*M.costIndex(s)/10000) end
function M.jobBonus(s,j)
 local city=M.city(s)
 local bonus=city.jobs+M.region(s).employment
 if city.focus=='Tecnologia' and (j.skill=='technology' or j.title=='Programador') then bonus=bonus+10 end
 if city.focus=='Comércio' and (j.skill=='business' or j.title=='Atendente') then bonus=bonus+8 end
 return bonus
end
return M
