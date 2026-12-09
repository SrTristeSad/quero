local P={}
local population=require('population')
P.MAX_RECORDS=population.MAX_RECORDS
P.MAX_LIVING=population.MAX_LIVING
P.living=population.living
P.list=population.list
local function clamp(n) return math.max(0,math.min(100,n)) end
local function roll(n) return math.random(100)<=n end
local names={'Lia','Marcos','Helena','João','Cecília','Rafael','Marta','Davi','Beatriz','Lucas','Ana','Miguel'}
local jobs={'Agricultor','Mecânico','Enfermeiro','Professor','Comerciante','Cozinheiro'}
local traits={'Solidário','Reservado','Pragmático','Corajoso'}
local function new(id,name)
    return {id=id,name=name or names[math.random(#names)],age=math.random(20,65),job=jobs[math.random(#jobs)],trait=traits[math.random(#traits)],trust=20,health=100,food=math.random(2,5),water=math.random(2,5),status='away',skill=math.random(1,5),bond=0,romance=0,affinity=0,interest=roll(75) and 1 or 0,since=0,lastProposal=0,kin=0}
end
function P.spawnChild(s,a,b)
    if #s.people>=P.MAX_RECORDS or P.living(s.people)>=P.MAX_LIVING then return nil end
    local n=new(#s.people+1)
    n.age=0; n.health=100; n.trust=50; n.status='camp'
    n.kin=(a.kin==1 or b.kin==1) and 1 or 0
    s.people[n.id]=n; P.sync(s); return n
end
function P.get(s,id)
    return s.people[id]
end
-- Romance é independente da amizade e depende da vontade do NPC.
function P.activePartner(s)
    for _,n in ipairs(s.people) do
        if n.status=='camp' and (n.romance==1 or n.romance==2) then return n end
    end
end
function P.relation(n)
    if n.kin==1 then return 'Familiar' end
    if n.romance==2 then return n.status=='dead' and 'Cônjuge falecido' or 'Casamento' end
    if n.romance==1 then return n.status=='dead' and 'Parceiro falecido' or 'Namoro' end
    if n.romance==3 then return 'Ex-parceiro' end
    return n.bond==1 and 'Amizade' or 'Conhecido'
end
local function breakup(s,n,log)
    n.romance=3; n.since=0; n.affinity=math.max(0,n.affinity-25)
    log(s,'O relacionamento com '..n.name..' terminou.')
end
function P.count(s)
    local c=0
    for _,n in ipairs(s.people) do if n.status=='camp' then c=c+1 end end
    return c
end
function P.capacity(s) return s.shelter+1+(s.settlement and 2*s.settlement.housing or 0)+(s.urban and s.urban.districts*4 or 0) end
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
    if s.pending==1 then return P.get(s,s.encounter) end
    local reserved=s.households and require('households').reserved(s) or 0
    local n,id=population.visit(s.people,math.random,reserved)
    if id then n=new(id); s.people[id]=n end
    if n then s.encounter=n.id; s.pending=1 end
    return n
end
function P.daily(s,log)
    for _,n in ipairs(s.people) do
        if n.status~='dead' then
            local birth=s.households and s.households.parents[n.id]
            if birth then
                local age=math.floor((s.day-birth.born)/365)
                if n.age<18 and age>=18 then log(s,n.name..' atingiu a idade adulta.') end
                n.age=age
            elseif (s.day-1)%365==0 then n.age=n.age+1 end
            if n.age>=95 then
                n.health=0; n.status='dead'; log(s,n.name..' faleceu de velhice.')
                if s.encounter==n.id then s.encounter=0; s.pending=0 end
            elseif n.status=='camp' then
                local fed=s.food>0 and s.water>0
                local personal=not fed and n.age>=18 and s.economy and s.economy.workers[n.id] and n.food>0 and n.water>0
                if fed or personal then
                    if fed then s.food=s.food-1; s.water=s.water-1
                    else n.food=n.food-1; n.water=n.water-1; fed=true end
                    n.trust=clamp(n.trust+3); n.health=clamp(n.health+3)
                else
                    n.trust=clamp(n.trust-15); n.health=clamp(n.health-8)
                    log(s,n.name..' está sem suprimentos.')
                end
                if n.health<=0 then n.status='dead'; log(s,n.name..' morreu.')
                elseif n.trust==0 and n.age>=18 then n.status='away'; n.bond=0; log(s,n.name..' deixou o abrigo.')
                elseif n.age>=18 and fed and s.school and require('school').teach(s,n) then
                    require('economy').teaching(s,n)
                elseif n.age>=18 and s.settlement and s.settlement.founded==1 and fed and n.health>=30 and require('settlement').work(s,n,log) then
                    -- Assigned work replaces spontaneous production.
                elseif n.age>=18 and fed and roll(25+n.skill*5) then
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
            if n.romance==1 or n.romance==2 then
                if n.status=='away' or (n.status=='camp' and n.trust<25) then
                    breakup(s,n,log)
                elseif n.status=='camp' and n.trust<50 then
                    n.affinity=clamp(n.affinity-5)
                end
            end
        end
    end
    P.sync(s)
end
function P.choose(s,id,log)
    local n=P.get(s,s.encounter)
    if not n or n.status~='away' then return false,'Encontro indisponível.' end
    if id=='invite' then
        if (s.family and require('family').occupied(s) or P.count(s))>=P.capacity(s) then return false,'Abrigo lotado. Reforce o abrigo.' end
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
    if n.age<18 and action~='talk' and action~='help' then return false,'Interação reservada a adultos.' end
    if s.households and require('households').partner(s,n.id) and (action=='affection' or action=='date' or action=='marry') then return false,'O morador já tem uma união.' end
    if n.kin==1 and (action=='affection' or action=='date' or action=='marry') then return false,'Esse personagem pertence à sua família.' end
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
    elseif action=='affection' then
        if n.bond~=1 then return false,'Construa uma amizade primeiro.' end
        if n.interest==0 then return false,n.name..' prefere manter apenas amizade.' end
        if n.affinity>=100 then return false,'Afinidade já está no máximo.' end
        if n.trust<50 or n.health<30 then return false,'A pessoa não está em condições para um encontro.' end
        n.affinity=clamp(n.affinity+(n.trait=='Reservado' and 8 or 12))
        n.trust=clamp(n.trust+2)
        log(s,'Você passou um tempo especial com '..n.name..'.')
    elseif action=='date' or action=='marry' then
        if n.age<18 or s.age<18 then return false,'Somente personagens adultos.' end
        if n.interest==0 then return false,n.name..' não tem interesse romântico.' end
        if n.lastProposal==s.day then return false,'Respeite o tempo da pessoa. Já houve um pedido hoje.' end
        if action=='date' then
            if n.romance==1 or n.romance==2 then return false,'Vocês já estão juntos.' end
            if P.activePartner(s) then return false,'Você já tem um relacionamento.' end
            if n.bond~=1 or n.trust<75 or n.affinity<50 then return false,'Namoro exige amizade, 75 de confiança e 50 de afinidade.' end
        else
            if n.romance~=1 then return false,'Vocês precisam estar namorando.' end
            if s.day-n.since<7 or n.trust<85 or n.affinity<80 then return false,'Casamento exige 7 dias de namoro, 85 de confiança e 80 de afinidade.' end
        end
        n.lastProposal=s.day
        local chance=clamp(75+math.floor((n.affinity-50)/2)-(n.trait=='Reservado' and 15 or 0))
        if not roll(chance) then
            log(s,n.name..' ainda não se sente preparado para esse compromisso.')
            return true,'O pedido foi recusado.',-4
        end
        n.romance=action=='date' and 1 or 2; n.since=s.day
        log(s,action=='date' and ('Você e '..n.name..' começaram a namorar.') or ('Você e '..n.name..' celebraram uma união no abrigo.'))
        P.sync(s); return true,nil,12
    elseif action=='breakup' then
        if n.romance~=1 and n.romance~=2 then return false,'Não existe relacionamento ativo.' end
        breakup(s,n,log); n.trust=clamp(n.trust-10); P.sync(s); return true,nil,-10
    else return false,'Ação inválida.' end
    P.sync(s); return true
end
local fields={'id','name','age','job','trait','trust','health','food','water','status','skill','bond','romance','affinity','interest','since','lastProposal','kin'}
function P.encode(n)
    local t={}; for _,k in ipairs(fields) do t[#t+1]=tostring(n[k]) end
    return table.concat(t,'|')
end
function P.decode(line)
    if not line then return nil end
    local t={}; for v in line:gmatch('[^|]+') do t[#t+1]=v end
    if #t~=12 and #t~=17 and #t~=#fields then return nil end
    local legacy=#t==12
    local n={}; for i,k in ipairs(fields) do n[k]=t[i] end
    if legacy then n.romance=0; n.affinity=0; n.interest=(tonumber(n.id) or 0)%5~=0 and 1 or 0; n.since=0; n.lastProposal=0 end
    if #t<18 then n.kin=0 end
    for _,k in ipairs({'id','age','trust','health','food','water','skill','bond','romance','affinity','interest','since','lastProposal','kin'}) do
        local v=tonumber(n[k]); if not v or v~=v or v<0 or v==math.huge or v%1~=0 then return nil end; n[k]=v
    end
    if n.trust>100 or n.health>100 or n.id<1 or n.bond>1 or n.skill<1 or n.skill>5 or not ({camp=true,away=true,dead=true})[n.status] then return nil end
    if n.kin>1 or (n.kin==1 and (n.romance==1 or n.romance==2)) or n.romance>3 or n.affinity>100 or n.interest>1 or ((n.romance==1 or n.romance==2) and (n.since<1 or n.age<18 or n.status=='away')) then return nil end
    return n
end
return P
