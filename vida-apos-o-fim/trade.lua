local T={}
T.goods={{id='food',label='Alimentos',base=3},{id='water',label='Água',base=2},{id='medicine',label='Medicamentos',base=8},{id='materials',label='Materiais',base=4}}
local goods={}
for _,g in ipairs(T.goods) do goods[g.id]=g end
local caravans={'Rota do Norte','Mercadores da Estrada','Comitiva do Vale'}
local function integer(n,a,b) return type(n)=='number' and n>=a and n<=b and n%1==0 end
function T.new(day)
    return {nextDay=day+2,untilDay=0,visits=0,deals=0,stock={food=0,water=0,medicine=0,materials=0}}
end
function T.active(s) return s.trade.untilDay>s.day end
function T.name(s) return caravans[(math.max(1,s.trade.visits)-1)%#caravans+1] end
function T.daily(s,log)
    local t=s.trade
    if t.untilDay>0 and s.day>=t.untilDay then
        t.untilDay=0
        for _,g in ipairs(T.goods) do t.stock[g.id]=0 end
        t.nextDay=s.day+5+(t.visits%3)
        log(s,'A caravana deixou a região.')
    end
    if t.untilDay==0 and s.day>=t.nextDay then
        t.visits=t.visits+1
        t.untilDay=s.day+2
        t.nextDay=0
        local v=t.visits
        t.stock={food=12+(v*7)%19,water=15+(v*11)%23,medicine=2+(v*3)%8,materials=8+(v*5)%15}
        log(s,T.name(s)..' chegou. Haverá comércio por dois dias.')
    end
end
-- Escassez é determinada pelo estoque da caravana. Margem evita arbitragem imediata.
function T.prices(s,id)
    local g=goods[id]
    if not g then return nil end
    local stock=s.trade.stock[id]
    local threshold=id=='medicine' and 5 or 15
    local factor=stock==0 and 170 or stock<threshold/2 and 145 or stock<threshold and 120 or stock>=threshold*2 and 85 or 100
    local mid=g.base*factor
    local discount=math.min(12,math.max(0,(s.character.attrs.charisma-3)*2))
    return math.ceil(mid*(120-discount)/10000),math.max(1,math.floor(mid*(75+discount)/10000))
end
function T.quote(s,give,take,qty)
    if not T.active(s) then return nil,'Nenhuma caravana disponível.' end
    if not goods[give] or not goods[take] or give==take or not integer(qty,1,10) then return nil,'Troca inválida.' end
    -- Value every unit at its marginal stock-dependent price; do not mutate the final quote state.
    local original=s.trade.stock[take]
    if original<qty then return nil,'Estoque insuficiente na caravana.' end
    local giveStock=s.trade.stock[give]
    local cost=0
    for i=1,qty do
        s.trade.stock[take]=original-i+1
        local marginal=T.prices(s,take)
        cost=cost+marginal
    end
    s.trade.stock[take]=original
    local units=0
    while cost>0 and units<1000 do
        s.trade.stock[give]=giveStock+units
        local _,value=T.prices(s,give)
        cost=cost-value; units=units+1
    end
    s.trade.stock[give]=giveStock
    if cost>0 then return nil,'Troca muito grande.' end
    return units
end
function T.exchange(s,give,take,qty,log)
    local cost,msg=T.quote(s,give,take,qty)
    if not cost then return false,msg end
    if s[give]<cost then return false,'Você não possui recursos suficientes.' end
    s[give]=s[give]-cost; s[take]=s[take]+qty
    s.trade.stock[give]=s.trade.stock[give]+cost
    s.trade.stock[take]=s.trade.stock[take]-qty
    s.trade.deals=s.trade.deals+1
    log(s,'Escambo: -'..cost..' '..goods[give].label..', +'..qty..' '..goods[take].label..'.')
    return true
end
function T.encode(t)
    return table.concat({t.nextDay,t.untilDay,t.visits,t.deals,t.stock.food,t.stock.water,t.stock.medicine,t.stock.materials},'|')
end
function T.decode(line,day)
    local fields={}; if line then for v in line:gmatch('[^|]+') do fields[#fields+1]=tonumber(v) end end
    if #fields~=8 then return nil end
    for i=1,8 do if not integer(fields[i],0,1000000000000) then return nil end end
    local t={nextDay=fields[1],untilDay=fields[2],visits=fields[3],deals=fields[4],stock={food=fields[5],water=fields[6],medicine=fields[7],materials=fields[8]}}
    if t.untilDay>0 then
        if t.untilDay<=day or t.untilDay>day+2 or t.nextDay~=0 or t.visits==0 then return nil end
    else
        if t.nextDay<=day or t.nextDay>day+7 then return nil end
        for _,g in ipairs(T.goods) do if t.stock[g.id]~=0 then return nil end end
    end
    return t
end
return T
