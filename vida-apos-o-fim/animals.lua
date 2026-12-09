local A={}
A.defs={
    {name='Galinhas',product='Ovos',cost=5,cycle=7,mature=14,meat=3,water=4,feed=4},
    {name='Cabras',product='Leite',cost=10,cycle=21,mature=30,meat=8,water=2,feed=2}
}
local function int(v,a,b) return type(v)=='number' and v>=a and v<=b and v%1==0 end
local function herd() return {female=0,male=0,young=0,age=0,cycle=0,health=100,output=0,meat=0} end
function A.new() return {pen=0,events=0,herds={herd(),herd()}} end
function A.count(h) return h.female+h.male+h.young end
function A.capacity(s,id) return s.animals.pen*(id==1 and 6 or 3) end
function A.needs(h,d)
    local n=A.count(h)
    return math.ceil(n/d.feed),math.ceil(n/d.water)
end
function A.action(s,action,id,log)
    local a=s.animals
    if action=='pen' then
        if a.pen>=math.min(5,s.shelter) then return false,'Amplie o abrigo primeiro ou limite atingido.' end
        local cost=4+2*a.pen
        if s.materials<cost then return false,'Materiais insuficientes.' end
        s.materials=s.materials-cost; a.pen=a.pen+1
        log(s,'Instalações de criação ampliadas.')
        return true
    end
    local d,h=A.defs[id],a.herds[id]
    if not d or not h then return false,'Espécie inválida.' end
    if action=='buy' then
        if not require('trade').active(s) then return false,'Aguarde uma caravana.' end
        if A.count(h)+2>A.capacity(s,id) then return false,'Espaço insuficiente para o casal.' end
        if h.health<50 then return false,'Recupere a saúde dos animais primeiro.' end
        if s.materials<d.cost then return false,'Materiais insuficientes.' end
        s.materials=s.materials-d.cost; s.trade.stock.materials=s.trade.stock.materials+d.cost
        -- Each caravan carries at most one breeding pair per species.
        if a.lastBuy and a.lastBuy[id]==s.trade.visits then
            s.materials=s.materials+d.cost; s.trade.stock.materials=s.trade.stock.materials-d.cost
            return false,'Esta caravana já vendeu seu casal desta espécie.'
        end
        a.lastBuy=a.lastBuy or {0,0}; a.lastBuy[id]=s.trade.visits
        h.female=h.female+1; h.male=h.male+1
        log(s,'Você adquiriu um casal de '..d.name..'.')
    elseif action=='harvest' then
        if h.male+h.female<1 then return false,'Não há animais adultos.' end
        if h.male>1 or h.female==0 then h.male=h.male-1 else h.female=h.female-1 end
        s.food=s.food+d.meat; h.meat=h.meat+d.meat
        if A.count(h)==0 then h.health=100; h.cycle=0 end
        log(s,'Abate: +'..d.meat..' alimentos de origem animal.')
    else return false,'Ação inválida.' end
    return true
end
function A.daily(s,log)
    local a=s.animals
    local reserve=require('family').count(s)+require('people').count(s)+1
    if s.family.pending and s.family.pending.mode=='birth' then reserve=reserve+1 end
    for i,d in ipairs(A.defs) do
        local h=a.herds[i]
        if A.count(h)>0 then
            local feed,water=A.needs(h,d)
            -- Garden provides forage without consuming harvested food.
            feed=math.max(0,feed-s.farm.garden)
            if s.food>=reserve+feed and s.water>=reserve+water then
                s.food=s.food-feed; s.water=s.water-water
                h.health=math.min(100,h.health+5)
                if h.health>=50 then
                    local output=h.female
                    s.food=s.food+output; h.output=h.output+output
                    if h.young>0 then
                        h.age=h.age+1
                        if h.age>=d.mature then
                            h.female=h.female+math.ceil(h.young/2); h.male=h.male+math.floor(h.young/2)
                            h.young=0; h.age=0
                        end
                    end
                    if h.young==0 and h.female>0 and h.male>0 and A.count(h)<A.capacity(s,i) then
                        h.cycle=h.cycle+1
                        if h.cycle>=d.cycle then
                            h.young=math.min(2,A.capacity(s,i)-A.count(h)); h.age=0; h.cycle=0
                            log(s,d.name..': nasceram '..h.young..' filhotes.')
                        end
                    else h.cycle=0 end
                end
            else
                h.health=math.max(0,h.health-20)
                a.events=a.events+1; log(s,d.name..': falta de alimento ou água.')
                if h.health==0 then
                    h.female=0; h.male=0; h.young=0; h.age=0; h.cycle=0; h.health=100
                    log(s,'A criação de '..d.name..' foi perdida.')
                end
            end
        end
    end
end
function A.encode(a)
    local row={a.pen,a.events,a.lastBuy and a.lastBuy[1] or 0,a.lastBuy and a.lastBuy[2] or 0}
    for _,h in ipairs(a.herds) do
        for _,k in ipairs({'female','male','young','age','cycle','health','output','meat'}) do row[#row+1]=h[k] end
    end
    return table.concat(row,'|')
end
function A.decode(line,s)
    local t={}
    for v in (line or ''):gmatch('[^|]+') do
        local n=tonumber(v); if not int(n,0,1000000000) then return nil end
        t[#t+1]=n
    end
    if #t~=20 or t[1]>math.min(5,s.shelter) or t[3]>s.trade.visits or t[4]>s.trade.visits then return nil end
    local a={pen=t[1],events=t[2],lastBuy={t[3],t[4]},herds={}}
    for i,d in ipairs(A.defs) do
        local j=4+(i-1)*8
        local h={female=t[j+1],male=t[j+2],young=t[j+3],age=t[j+4],cycle=t[j+5],health=t[j+6],output=t[j+7],meat=t[j+8]}
        if A.count(h)>a.pen*(i==1 and 6 or 3) or h.age>=d.mature or h.cycle>=d.cycle or h.health>100 or h.health==0 or (h.young==0 and h.age~=0) then return nil end
        a.herds[i]=h
    end
    return a
end
return A
