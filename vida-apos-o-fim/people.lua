local P={}
local function clamp(n) return math.max(0,math.min(100,n)) end
local function roll(n) return math.random(100)<=n end
local names={'Lia','Marcos','Helena','João','Cecília','Rafael','Marta','Davi','Beatriz','Lucas','Ana','Miguel'}
local jobs={'Agricultor','Mecânico','Enfermeiro','Professor','Comerciante','Cozinheiro'}
local traits={'Solidário','Reservado','Pragmático','Corajoso'}
local function new(id,name)
    return {id=id,name=name or names[math.random(#names)],age=math.random(20,65),job=jobs[math.random(#jobs)],trait=traits[math.random(#traits)],trust=20,health=100,food=math.random(2,5),water=math.random(2,5),status='away',skill=math.random(1,5),bond=0}
end
function P.get(s,id)
    for _,n in ipairs(s.people) do if n.id==id then return n end end
end
function P.count(s)
    local c=0
    for _,n in ipairs(s.people) do if n.status=='camp' then c=c+1 end end
    return c
end
function P.capacity(s) return s.shelter+1 end
function P.sync(s)
    s.companion=0; s.trust=0
    for _,n in ipairs(s.people) do
        if n.status=='camp' then s.companion=1; s.trust=n.trust; break end
    end
end
function P.init(s)
    if s.people then return end
    s.people={}; s.encounter=0
    if s.companion==1 or s.pending==1 then
        local n=new(1,'Lia'); n.age=28; n.trust=s.trust
        n.status=s.companion==1 and 'camp' or 'away'
        s.people[1]=n
        if s.pending==1 then s.encounter=1 end
    end
    P.sync(s)
end
function P.meet(s)
    P.init(s)
    local candidates={}
    for _,n in ipairs(s.people) do if n.status=='away' then candidates[#candidates+1]=n end end
    local n
    if #candidates>0 and (roll(45) or #s.people>=40) then
        n=candidates[math.random(#candidates)]
    elseif #s.people<40 then
        n=new(#s.people+1); s.people[#s.people+1]=n
    end
    if n then s.encounter=n.id; s.pending=1 end
    return n
end
function P.daily(s,log)
    for _,n in ipairs(s.people) do
        if n.status~='dead' then
            if (s.day-1)%365==0 then n.age=n.age+1 end
            if n.status=='camp' then
                if s.food>0 and s.water>0 then
                    s.food=s.food-1; s.water=s.water-1
                    n.trust=clamp(n.trust+3); n.health=clamp(n.health+3)
                else
                    n.trust=clamp(n.trust-15); n.health=clamp(n.health-8)
                    log(s,n.name..' está sem suprimentos.')
                end
                if n.health<=0 then n.status='dead'; log(s,n.name..' morreu.')
                elseif n.trust==0 then n.status='away'; n.bond=0; log(s,n.name..' deixou o abrigo.')
                elseif roll(25+n.skill*5) then
                    if n.job=='Agricultor' or n.job=='Cozinheiro' then s.food=s.food+2; log(s,n.name..' conseguiu 2 alimentos.')
                    elseif n.job=='Enfermeiro' then s.medicine=s.medicine+1; log(s,n.name..' conseguiu um medicamento.')
                    elseif n.job=='Mecânico' then s.materials=s.materials+2; log(s,n.name..' trouxe materiais.')
                    else s.water=s.water+2; log(s,n.name..' conseguiu água.') end
                end
            else
                n.food=math.max(0,n.food-1); n.water=math.max(0,n.water-1)
                if roll(70) then n.food=n.food+math.random(1,3) end
                if roll(75) then n.water=n.water+math.random(1,3) end
                if n.food==0 or n.water==0 then n.health=clamp(n.health-10) else n.health=clamp(n.health+2) end
                if roll(8) then n.health=clamp(n.health-math.random(8,20)) end
                if n.health==0 then n.status='dead'; if s.encounter==n.id then s.encounter=0; s.pending=0 end end
            end
        end
    end
    P.sync(s)
end
function P.choose(s,id,log)
    local n=P.get(s,s.encounter)
    if not n or n.status~='away' then return false,'Encontro indisponível.' end
    if id=='invite' then
        if P.count(s)>=P.capacity(s) then return false,'Abrigo lotado. Reforce o abrigo.' end
        if n.trait=='Reservado' and n.trust<30 then return false,'Ainda não confia em você. Ofereça ajuda.' end
        n.status='camp'; n.trust=math.max(n.trust,45); log(s,n.name..' passou a morar no abrigo.')
    elseif id=='share' then
        if s.food<1 then return false,'Sem alimento para compartilhar.' end
        s.food=s.food-1; n.food=n.food+1; n.trust=clamp(n.trust+15); log(s,'Você ajudou '..n.name..'.')
        return true,nil,true
    elseif id=='leave' then log(s,'Você se despediu de '..n.name..'.')
    else return false,'Escolha inválida.' end
    s.pending=0; s.encounter=0; P.sync(s)
    return true
end
function P.interact(s,id,action,log)
    local n=P.get(s,id)
    if not n or n.status~='camp' then return false,'Sobrevivente indisponível.' end
    if action=='talk' then
        n.trust=clamp(n.trust+(n.trait=='Reservado' and 5 or 8)); log(s,'Você conversou com '..n.name..'.')
    elseif action=='help' then
        if s.medicine<1 then return false,'Sem medicamentos.' end
        if n.health>=100 then return false,'A saúde já está completa.' end
        s.medicine=s.medicine-1; n.health=clamp(n.health+30); n.trust=clamp(n.trust+10); log(s,'Você cuidou de '..n.name..'.')
    elseif action=='friend' then
        if n.trust<65 then return false,'É necessário ter 65 de confiança.' end
        if n.bond==1 then return false,'Vocês já são amigos.' end
        n.bond=1; log(s,'Você e '..n.name..' se tornaram amigos.')
    else return false,'Ação inválida.' end
    P.sync(s); return true
end
local fields={'id','name','age','job','trait','trust','health','food','water','status','skill','bond'}
function P.encode(n)
    local t={}; for _,k in ipairs(fields) do t[#t+1]=tostring(n[k]) end
    return table.concat(t,'|')
end
function P.decode(line)
    if not line then return nil end
    local t={}; for v in line:gmatch('[^|]+') do t[#t+1]=v end
    if #t~=#fields then return nil end
    local n={}; for i,k in ipairs(fields) do n[k]=t[i] end
    for _,k in ipairs({'id','age','trust','health','food','water','skill','bond'}) do
        local v=tonumber(n[k]); if not v or v~=v or v<0 or v==math.huge or v%1~=0 then return nil end; n[k]=v
    end
    if n.trust>100 or n.health>100 or n.id<1 or n.bond>1 or n.skill<1 or n.skill>5 or not ({camp=true,away=true,dead=true})[n.status] then return nil end
    return n
end
return P
