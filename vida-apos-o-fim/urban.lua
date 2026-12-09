local U={}
U.names={'Assentamento','Vila','Cidade'}
U.services={
    {id='sanitation',name='Saneamento',tier=1,cost=8},
    {id='clinic',name='Posto de saúde',tier=1,cost=10},
    {id='warehouse',name='Armazém comunitário',tier=2,cost=12}
}
function U.new() return {tier=1,districts=0,sanitation=0,clinic=0,warehouse=0,serviceDays=0} end
function U.population(s)
    local n=1
    for _,p in ipairs(s.people) do if p.status=='camp' then n=n+1 end end
    for _,c in ipairs(s.family.children) do if c.health>0 and c.promoted~=1 then n=n+1 end end
    return n
end
function U.extra(s) return s.urban and s.urban.districts*4 or 0 end
function U.districtLimit(s) return (s.urban.tier-1)*2 end
function U.requirements(s)
    local t=s.urban.tier
    if t==3 then return nil end
    if t==1 then return {population=8,housing=3,defense=2,school=1,tech=2,materials=16}
    else return {population=18,housing=5,defense=4,school=2,tech=4,materials=30,districts=2,sanitation=1,clinic=1} end
end
function U.ready(s)
    local q=U.requirements(s)
    if not q or s.settlement.founded~=1 then return false end
    return U.population(s)>=q.population and s.settlement.housing>=q.housing
        and s.settlement.defense>=q.defense and s.school.level>=q.school
        and s.tech.level>=q.tech and s.materials>=q.materials
        and s.urban.districts>=(q.districts or 0) and s.urban.sanitation>=(q.sanitation or 0)
        and s.urban.clinic>=(q.clinic or 0)
end
function U.action(s,id,log)
    local u=s.urban
    if s.settlement.founded~=1 then return false,'Funde o assentamento primeiro.' end
    if id=='promote' then
        local q=U.requirements(s)
        if not q or not U.ready(s) then return false,'Os requisitos de desenvolvimento não foram atingidos.' end
        s.materials=s.materials-q.materials; u.tier=u.tier+1
        log(s,'A comunidade tornou-se uma '..U.names[u.tier]..'.')
    elseif id=='district' then
        if u.districts>=U.districtLimit(s) then return false,'Limite de bairros atingido neste estágio.' end
        local cost=10+u.districts*4
        if s.materials<cost then return false,'Materiais insuficientes.' end
        s.materials=s.materials-cost; u.districts=u.districts+1
        log(s,'Novo bairro residencial: +4 vagas.')
    else
        local d
        for _,v in ipairs(U.services) do if v.id==id then d=v; break end end
        if not d or u.tier<d.tier then return false,'Serviço indisponível.' end
        if u[id]>=1 then return false,'Serviço já construído.' end
        if s.materials<d.cost then return false,'Materiais insuficientes.' end
        s.materials=s.materials-d.cost; u[id]=1
        log(s,d.name..' construído.')
    end
    return true
end
function U.daily(s,log)
    if not s.urban or s.settlement.founded~=1 then return end
    local u=s.urban
    local used=false
    if u.sanitation==1 and s.water>=U.population(s)+2 then
        s.water=s.water-2
        s.climate.hygiene=math.min(100,s.climate.hygiene+5)
        used=true
    end
    if u.clinic==1 and s.medicine>0 then
        local target
        for _,n in ipairs(s.people) do
            if n.status=='camp' and n.health>0 and n.health<70 and (not target or n.health<target.health) then target=n end
        end
        if target then
            s.medicine=s.medicine-1; target.health=math.min(100,target.health+10)
            log(s,'O posto de saúde cuidou de '..target.name..'.')
            used=true
        end
    end
    if used then u.serviceDays=u.serviceDays+1 end
end
function U.raidLoss(s,loss)
    return math.max(0,loss-(s.urban and s.urban.warehouse or 0))
end
function U.encode(u)
    return table.concat({u.tier,u.districts,u.sanitation,u.clinic,u.warehouse,u.serviceDays},'|')
end
function U.decode(line,s)
    local a={}
    for v in (line or ''):gmatch('[^|]+') do
        local n=tonumber(v)
        if not n or n<0 or n%1~=0 or n>1000000000 then return nil end
        a[#a+1]=n
    end
    if #a~=6 or a[1]<1 or a[1]>3 or a[2]>(a[1]-1)*2 or a[3]>1 or a[4]>1 or a[5]>1 or a[6]>s.day then return nil end
    if a[1]==1 and a[5]>0 then return nil end
    if s.settlement.founded==0 and (a[1]~=1 or a[2]+a[3]+a[4]+a[5]+a[6]~=0) then return nil end
    if a[1]==3 and (a[2]<2 or a[3]~=1 or a[4]~=1) then return nil end
    return {tier=a[1],districts=a[2],sanitation=a[3],clinic=a[4],warehouse=a[5],serviceDays=a[6]}
end
return U
