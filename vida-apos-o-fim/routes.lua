local R={}
R.defs={
    {give='water',take='food',cost=3,amount=5,days=2},
    {give='food',take='water',cost=3,amount=5,days=2},
    {give='food',take='water',cost=4,amount=5,days=3}
}
function R.new()
    local r={events=0,links={}}
    for i=1,#R.defs do r.links[i]={active=0,nextDay=0,due=0,delayed=0,deliveries=0,failures=0} end
    return r
end
function R.allowed(s,id)
    local f=s.factions[id]
    return s.settlement.founded==1 and f and f.known==1 and f.pact==1 and f.population>0
end
function R.risk(s,id)
    local tension=0
    for i,d in ipairs(require('territory').defs) do
        if d.a==id or d.b==id then tension=math.max(tension,s.territory.regions[i].tension) end
    end
    return math.max(0,tension-s.factions[id].defense*5-s.settlement.defense*5)
end
local function event(s,log,msg)
    s.routes.events=s.routes.events+1; log(s,msg)
end
local function name(id) return require('factions').defs[id].name end
local function refund(s,id)
    local d=R.defs[id]; local f=s.factions[id]
    s[d.give]=s[d.give]+d.cost
    f[d.take]=math.min(1000000,f[d.take]+d.amount)
end
function R.action(s,id,action,log)
    local q=s.routes.links[id]
    if not q then return false,'Rota desconhecida.' end
    if action=='open' then
        if q.active==1 then return false,'Rota já aberta.' end
        if not R.allowed(s,id) then return false,'Requer assentamento e aliança ativa.' end
        if s.materials<4 then return false,'Requer 4 materiais.' end
        s.materials=s.materials-4; q.active=1; q.nextDay=s.day+1
        log(s,'Rota comercial estabelecida com '..name(id)..'.')
    elseif action=='close' then
        if q.active==0 then return false,'Rota já encerrada.' end
        if q.due>0 then refund(s,id) end
        q.active=0; q.nextDay=0; q.due=0; q.delayed=0
        log(s,'Rota encerrada; cargas pendentes devolvidas.')
    else return false,'Ação desconhecida.' end
    return true
end
function R.daily(s,log)
    if not s.routes then return end
    local reserve=require('family').occupied(s)+1
    for id,q in ipairs(s.routes.links) do
        local d,f=R.defs[id],s.factions[id]
        if q.active==1 then
            if not R.allowed(s,id) then
                if q.due>0 then refund(s,id) end
                q.active=0; q.nextDay=0; q.due=0; q.delayed=0
                q.failures=q.failures+1
                event(s,log,'Rota suspensa: aliança com '..name(id)..' indisponível.')
            elseif q.due>0 and s.day>=q.due then
                if q.delayed==0 and R.risk(s,id)>=40 then
                    q.delayed=1; q.due=s.day+1
                    event(s,log,'Tensão regional atrasou a carga de '..name(id)..'.')
                else
                    s[d.take]=s[d.take]+d.amount
                    f[d.give]=math.min(1000000,f[d.give]+d.cost)
                    q.deliveries=q.deliveries+1; q.due=0; q.delayed=0; q.nextDay=s.day+7
                    log(s,'Carga entregue por '..name(id)..': +'..d.amount..' '..(d.take=='food' and 'alimentos' or 'águas')..'.')
                end
            elseif q.due==0 and s.day>=q.nextDay then
                local foreignReserve=math.ceil(f.population/6)*5
                if s[d.give]>=reserve+d.cost and s.materials>=1 and f[d.take]>=foreignReserve+d.amount then
                    s[d.give]=s[d.give]-d.cost; s.materials=s.materials-1
                    f[d.take]=f[d.take]-d.amount
                    q.due=s.day+d.days; q.nextDay=0
                    log(s,'Mercadorias partiram para '..name(id)..'.')
                else
                    q.nextDay=s.day+3; q.failures=q.failures+1
                    event(s,log,'Rota de '..name(id)..' aguarda suprimentos.')
                end
            end
        end
    end
end
function R.encode(r)
    local out={r.events}
    for _,q in ipairs(r.links) do
        for _,v in ipairs({q.active,q.nextDay,q.due,q.delayed,q.deliveries,q.failures}) do out[#out+1]=v end
    end
    return table.concat(out,'|')
end
function R.decode(line,s)
    local a={}
    for v in (line or ''):gmatch('[^|]+') do
        local n=tonumber(v)
        if not n or n<0 or n%1~=0 or n>1000000000 then return nil end
        a[#a+1]=n
    end
    if #a~=19 then return nil end
    local r=R.new(); r.events=a[1]
    for i,q in ipairs(r.links) do
        local j=2+(i-1)*6
        q.active,q.nextDay,q.due,q.delayed,q.deliveries,q.failures=a[j],a[j+1],a[j+2],a[j+3],a[j+4],a[j+5]
        if q.active>1 or q.delayed>1 then return nil end
        if q.active==0 then
            if q.nextDay~=0 or q.due~=0 or q.delayed~=0 then return nil end
        elseif s.settlement.founded~=1 or s.factions[i].known~=1 then return nil
        elseif q.due>0 then
            if q.nextDay~=0 or q.due<=s.day or q.due>s.day+R.defs[i].days then return nil end
        elseif q.nextDay<=s.day or q.nextDay>s.day+7 or q.delayed~=0 then return nil end
    end
    return r
end
return R
