local V={}
local sites=require('sites')
V.vehicles={
    {name='Motocicleta',cost=4,fuel=1,wear=8,speed=.60,bonus=1},
    {name='Carro',cost=7,fuel=2,wear=6,speed=.50,bonus=2},
    {name='Furgão',cost=10,fuel=3,wear=5,speed=.65,bonus=4}
}
V.regions={
    {name='Ferro-velho',hours=6,risk=20,resource='materials',amount=3},
    {name='Depósito rodoviário',hours=10,risk=30,resource='fuel',amount=4},
    {name='Entreposto rural',hours=12,risk=35,resource='food',amount=5}
}
function V.new()
    return {found=0,condition={0,0,0},selected=0,visits={0,0,0},trips=0}
end
function V.action(s,action,id,log)
    local q=s.transport
    if type(id)~='number' or id%1~=0 then return false,'Veículo inválido.' end
    if action=='select' and id==0 then q.selected=0; return true end
    local d=V.vehicles[id]
    if not d then return false,'Veículo inválido.' end
    if action=='recover' then
        if s.tech.level<1 or q.found<id then return false,'Requer oficina e veículo localizado.' end
        if q.condition[id]>0 then return false,'Veículo já recuperado.' end
        if s.materials<d.cost then return false,'Materiais insuficientes.' end
        s.materials=s.materials-d.cost; q.condition[id]=70; log(s,d.name..' recuperado.')
    elseif action=='repair' then
        if s.tech.level<1 or q.condition[id]==0 or q.condition[id]>=100 then return false,'Reparo indisponível.' end
        if s.materials<2 then return false,'Requer 2 materiais.' end
        s.materials=s.materials-2; q.condition[id]=math.min(100,q.condition[id]+25)
        log(s,d.name..' reparado.')
    elseif action=='select' then
        if q.condition[id]==0 then return false,'Veículo indisponível.' end
        q.selected=id
    else return false,'Ação desconhecida.' end
    return true
end
function V.quote(s,id)
    local r=V.regions[id]
    if not r then return nil,'Região desconhecida.' end
    local q=s.transport
    if id>1 and q.visits[id-1]==0 then return nil,'Explore a região anterior primeiro.' end
    local risk=s.sites and sites.risk(s,id) or r.risk
    local d=V.vehicles[q.selected]
    if not d then return {hours=r.hours,fuel=0,wear=0,bonus=0,risk=risk} end
    local wear=d.wear+id-1
    if q.condition[q.selected]<wear then return nil,'Veículo precisa de reparo.' end
    local fuel=d.fuel+(id==3 and 1 or 0)
    if s.tech.fuel<fuel then return nil,'Combustível insuficiente.' end
    return {hours=math.ceil(r.hours*d.speed),fuel=fuel,wear=wear,bonus=d.bonus,risk=math.max(5,risk-10)}
end
function V.depart(s,id)
    local trip,msg=V.quote(s,id)
    if not trip then return nil,msg end
    s.tech.fuel=s.tech.fuel-trip.fuel
    local q=s.transport
    if q.selected>0 then
        q.condition[q.selected]=q.condition[q.selected]-trip.wear
        if q.condition[q.selected]==0 then q.selected=0 end
    end
    return trip
end
function V.arrive(s,id,trip,log)
    local q=s.transport; local r=V.regions[id]
    q.visits[id]=q.visits[id]+1; q.trips=q.trips+1
    local amount=r.amount+trip.bonus
    if s.sites then amount=sites.collect(s,id,amount,r.resource=='fuel' and 100-s.tech.fuel or amount) end
    if r.resource=='fuel' then
        amount=math.min(amount,100-s.tech.fuel); s.tech.fuel=s.tech.fuel+amount
    else s[r.resource]=s[r.resource]+amount end
    log(s,r.name..': +'..amount..' '..(r.resource=='fuel' and 'combustível' or r.resource=='food' and 'alimentos' or 'materiais')..'.')
    if id==1 and q.found<3 then
        q.found=q.found+1; log(s,'Localizado: '..V.vehicles[q.found].name..'.')
    end
end
function V.encode(q)
    return table.concat({q.found,q.selected,q.condition[1],q.condition[2],q.condition[3],q.visits[1],q.visits[2],q.visits[3],q.trips},'|')
end
function V.decode(line)
    local a={}
    for v in (line or ''):gmatch('[^|]+') do
        local n=tonumber(v)
        if not n or n<0 or n%1~=0 or n>1000000000 then return nil end
        a[#a+1]=n
    end
    if #a~=9 or a[1]>3 or a[2]>3 or a[1]>a[6] or a[6]+a[7]+a[8]~=a[9] then return nil end
    if (a[7]>0 and a[6]==0) or (a[8]>0 and a[7]==0) then return nil end
    for i=1,3 do if a[i+2]>100 or (i>a[1] and a[i+2]>0) then return nil end end
    if a[2]>0 and a[a[2]+2]==0 then return nil end
    return {found=a[1],selected=a[2],condition={a[3],a[4],a[5]},visits={a[6],a[7],a[8]},trips=a[9]}
end
return V
