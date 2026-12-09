local F={}
F.defs={
    {name='Refúgio do Vale',leader='Helena',specialty='Agricultura',population=24,food=48,water=48,defense=3,production=3},
    {name='Estação Aurora',leader='Rafael',specialty='Água',population=18,food=36,water=54,defense=4,production=2},
    {name='Fortaleza da Estrada',leader='Marta',specialty='Defesa',population=30,food=60,water=60,defense=6,production=2}
}
local function clamp(n,a,b) return math.max(a,math.min(b,n)) end
local function int(n,a,b) return type(n)=='number' and n>=a and n<=b and n%1==0 end
function F.new()
    local result={}
    for i,d in ipairs(F.defs) do
        result[i]={id=i,population=d.population,food=d.food,water=d.water,defense=d.defense,production=d.production,reputation=0,pact=0,known=0,lastVisit=0,leader=1,aid=0}
    end
    return result
end
function F.leader(n)
    if n.population==0 then return 'Sem liderança' end
    local d=F.defs[n.id]
    return n.leader==1 and d.leader or ('Conselho '..n.leader)
end
function F.status(n)
    if n.population==0 then return 'Abandonado' end
    if n.pact==1 then return 'Aliado' end
    if n.reputation<=-40 then return 'Hostil' end
    if n.reputation>=40 then return 'Amigável' end
    return 'Neutro'
end
function F.daily(s,log)
    for i,n in ipairs(s.factions) do
        if n.population>0 then
            local d=F.defs[i]
            local need=math.max(1,math.ceil(n.population/6))
            local food=math.floor(n.population/7)+n.production+(i==1 and 2 or 0)
            local water=math.floor(n.population/7)+n.production+(i==2 and 3 or 0)
            local cap=math.max(20,n.population*8)
            n.food=math.min(cap,n.food+food)
            n.water=math.min(cap,n.water+water)
            if n.food<need or n.water<need then
                n.population=math.max(0,n.population-1)
                if n.known==1 and s.day%7==0 then log(s,d.name..' está enfrentando escassez.') end
            end
            n.food=math.max(0,n.food-need); n.water=math.max(0,n.water-need)
            if (s.day+i*3)%17==0 and n.population>0 then
                local loss=math.max(0,3-n.defense)
                n.population=math.max(0,n.population-loss)
                n.food=math.max(0,n.food-2)
                if n.known==1 and loss>0 then log(s,d.name..' perdeu moradores em um ataque de infectados.') end
            end
            if (s.day+i)%30==0 and n.population>0 and n.food>=need*5 and n.water>=need*5 and n.population<120 then
                n.population=n.population+1
                n.food=n.food-need; n.water=n.water-need
            end
            if (s.day+i)%365==0 and n.population>0 then
                n.leader=n.leader+1
                if n.known==1 then log(s,d.name..' renovou sua liderança.') end
            end
            if n.population==0 then
                n.pact=0
                if n.known==1 then log(s,d.name..' foi abandonado.') end
            elseif n.pact==1 and s.day%7==0 then
                if n.food>=need*5 and n.water>=need*5 then
                    n.food=n.food-2; n.water=n.water-2
                    s.food=s.food+2; s.water=s.water+2
                    log(s,'Apoio de '..d.name..': +2 alimentos e +2 águas.')
                end
            end
        end
    end
end
function F.action(s,id,action,log)
    local n=s.factions[id]; local d=F.defs[id]
    if not n or n.population==0 then return false,'Assentamento indisponível.' end
    if action=='contact' then
        if n.known==1 then return false,'Contato já estabelecido.' end
        n.known=1; n.lastVisit=s.day
        log(s,'Você estabeleceu contato com '..d.name..'.')
    elseif n.known~=1 then return false,'Estabeleça contato primeiro.'
    elseif n.lastVisit==s.day then return false,'Você já negociou com esta comunidade hoje.'
    elseif action=='aid' then
        if s.food<3 or s.water<3 then return false,'São necessários 3 alimentos e 3 águas.' end
        s.food=s.food-3; s.water=s.water-3; n.food=n.food+3; n.water=n.water+3
        n.reputation=clamp(n.reputation+12,-100,100); n.aid=n.aid+1
        log(s,'Você enviou suprimentos para '..d.name..'.')
    elseif action=='defense' then
        if s.materials<4 then return false,'São necessários 4 materiais.' end
        if n.defense>=10 then return false,'Defesa no nível máximo.' end
        s.materials=s.materials-4; n.defense=n.defense+1
        n.reputation=clamp(n.reputation+10,-100,100)
        log(s,'Você ajudou a reforçar as defesas de '..d.name..'.')
    elseif action=='pact' then
        if n.pact==1 then return false,'Já existe uma aliança.' end
        if n.reputation<60 then return false,'É necessário ter 60 de reputação.' end
        n.pact=1; log(s,'Aliança firmada com '..d.name..'.')
    elseif action=='withdraw' then
        if n.pact~=1 then return false,'Não há aliança ativa.' end
        n.pact=0; n.reputation=clamp(n.reputation-20,-100,100)
        log(s,'Aliança encerrada com '..d.name..'.')
    else return false,'Ação desconhecida.' end
    n.lastVisit=s.day
    return true
end
function F.encode(s)
    local out={}
    for _,n in ipairs(s.factions) do
        out[#out+1]=table.concat({n.population,n.food,n.water,n.defense,n.production,n.reputation,n.pact,n.known,n.lastVisit,n.leader,n.aid},'|')
    end
    return out
end
function F.decode(lines,pos,day)
    local out={}
    for i=1,#F.defs do
        local t={}
        for v in (lines[pos] or ''):gmatch('[^|]+') do t[#t+1]=tonumber(v) end
        if #t~=11 then return nil end
        local limits={{0,120},{0,1000000},{0,1000000},{0,10},{0,10},{-100,100},{0,1},{0,1},{0,day},{1,1000000},{0,1000000}}
        for j,b in ipairs(limits) do if not int(t[j],b[1],b[2]) then return nil end end
        if (t[1]==0 or t[8]==0) and t[7]==1 then return nil end
        out[i]={id=i,population=t[1],food=t[2],water=t[3],defense=t[4],production=t[5],reputation=t[6],pact=t[7],known=t[8],lastVisit=t[9],leader=t[10],aid=t[11]}
        pos=pos+1
    end
    return out,pos
end
return F
