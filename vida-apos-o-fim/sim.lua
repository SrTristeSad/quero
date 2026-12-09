local M = {}
local people=require('people')
M.people=people
local character=require('character')
M.character=character
local family=require('family')
M.family=family
local routine=require('routine')
local farm=require('farm')
M.farm=farm
local legacy=require('legacy')
M.legacy=legacy
local trade=require('trade')
M.trade=trade
local factions=require('factions')
M.factions=factions
local settlement=require('settlement')
M.settlement=settlement
local territory=require('territory')
M.territory=territory
local politics=require('politics')
M.politics=politics
local animals=require('animals')
M.animals=animals
local story=require('story')
M.story=story
local gear=require('gear')
M.gear=gear
local climate=require('climate')
M.climate=climate
local tech=require('tech')
M.tech=tech
local clock=require('clock')
local households=require('households')
M.households=households
local economy=require('economy')
M.economy=economy
local school=require('school')
M.school=school
local urban=require('urban')
M.urban=urban
local routes=require('routes')
M.routes=routes
local transport=require('transport')
M.transport=transport
local sites=require('sites')
M.sites=sites
local clamp = function(v,a,b) return math.max(a,math.min(b,v)) end
local function log(s,t)
    table.insert(s.log,1,t)
    while #s.log > 12 do table.remove(s.log) end
end
local function stat(s,k,n) s[k]=clamp(s[k]+n,0,100) end
local function roll(n) return math.random(100)<=n end
M.origins = {
    {name='Mecânico', skill=3, food=4, water=5, medicine=1, materials=3},
    {name='Enfermeiro', skill=1, food=4, water=5, medicine=4, materials=1},
    {name='Estudante', skill=2, food=5, water=6, medicine=1, materials=1},
}
function M.new(origin,draft)
    local o=M.origins[origin or 1]
    if not o then return nil end
    local q=character.make(o.name,draft)
    if not q then return nil end
    return {sites=sites.new(),transport=transport.new(),routes=routes.new(),urban=urban.new(),school=school.new(),economy=economy.new(),households=households.new(),tech=tech.new(),climate=climate.new(),gear=gear.new(),story=story.new(1),animals=animals.new(),politics=politics.new(),territory=territory.new(),settlement=settlement.new(),factions=factions.new(),trade=trade.new(1),legacy=legacy.new(),farm=farm.new(),family=family.new(),character=q,people={},encounter=0,origin=o.name, day=1,hour=8,age=draft and draft.age or 28,health=100, hunger=85, thirst=85, energy=100, morale=75, food=o.food,water=o.water,medicine=o.medicine,materials=o.materials,skill=o.skill, shelter=1, trust=0,companion=0, infected=0,dead=0, pending=0, log={'Você encontrou um abrigo improvisado. O mundo não é mais o mesmo.'}}
end
local function attr(s,id) return s.character.attrs[id] end
local function award(s,n)
    if character.gain(s.character,n) then log(s,'Você subiu para o nível '..s.character.level..'. Use o ponto na ficha.') end
end
function M.upgrade(s,id)
    if s.dead==1 or s.pending~=0 or story.pending(s) then return false,'Ação indisponível.' end
    if not character.upgrade(s.character,id) then return false,'Sem pontos disponíveis ou atributo no máximo.' end
    return true
end
local function daily(s)
    local current=family.get(s,s.legacy.current)
    if current then s.age=family.age(s,current)
    elseif (s.day-1)%365==0 then s.age=s.age+1 end
    if s.age>=95 then s.health=0 end
    factions.daily(s,log)
    territory.daily(s,log)
    routes.daily(s,log)
    sites.daily(s)
    trade.daily(s,log)
    farm.daily(s,log)
    tech.daily(s,log)
    school.prepare(s)
    economy.plan(s)
    people.daily(s,log)
    family.daily(s,log)
    households.daily(s,log)
    school.daily(s,log)
    urban.daily(s,log)
    animals.daily(s,log)
    economy.market(s,log)
    settlement.daily(s,log)
    politics.daily(s,log)
    story.daily(s,log)
    if roll(25) then stat(s,'morale',-5); log(s,'Gritos distantes interromperam o silêncio da noite.') end
end
local function death(s)
    s.dead=1; s.pending=0; s.encounter=0; s.family.pending=nil
    local current=family.get(s,s.legacy.current); if current then current.health=0 end
    politics.death(s,log)
    story.clear(s)
    log(s,s.age>=95 and 'Você faleceu de velhice.' or 'Sua história terminou.')
end
local function advance(s,h,outdoors)
    if s.infected==1 and s.health>0 then log(s,'A infecção está se agravando.') end
    return clock.run(s,h,outdoors,function(state,hours,exposed)
        climate.tick(state,hours,exposed,log)
    end,daily,death)
end
function M.succeed(s,id)
    local ok,msg=legacy.succeed(s,id,log)
    if ok then households.propagateKin(s); s.climate=climate.new(); politics.succession(s,log) end
    return ok,msg
end
function M.urbanAction(s,id)
    if s.dead==1 or s.pending~=0 or story.pending(s) then return false,'Ação indisponível.' end
    if s.settlement.founded==1 and not politics.isLeader(s) then return false,'A administração pertence ao líder eleito.' end
    if s.energy<15 then return false,'Você precisa descansar.' end
    local ok,msg=urban.action(s,id,log)
    if ok then advance(s,4) end
    return ok,msg
end
function M.schoolAction(s,id,value)
    if s.dead==1 or s.pending~=0 or story.pending(s) then return false,'Ação indisponível.' end
    if s.settlement.founded==1 and not politics.isLeader(s) then return false,'A administração pertence ao líder eleito.' end
    if s.energy<15 and id=='build' then return false,'Você precisa descansar.' end
    local ok,msg=school.action(s,id,value,log)
    if ok and id=='build' then advance(s,4) end
    return ok,msg
end
function M.techAction(s,id)
    if s.dead==1 or s.pending~=0 or story.pending(s) then return false,'Ação indisponível.' end
    if s.settlement.founded==1 and not politics.isLeader(s) then return false,'A administração pertence ao líder eleito.' end
    if s.energy<15 and id~='toggle' then return false,'Você precisa descansar.' end
    local ok,msg=tech.action(s,id,log)
    if ok and id~='toggle' then
        advance(s,id=='build' and 4 or 2)
        if s.dead==0 then award(s,8) end
    end
    return ok,msg
end
function M.healthAction(s,id)
    if s.dead==1 or s.pending~=0 or story.pending(s) then return false,'Ação indisponível.' end
    local ok,msg=climate.action(s,id,log)
    if ok then advance(s,1) end
    return ok,msg
end
function M.gearAction(s,action,id)
    if s.dead==1 or s.pending~=0 or story.pending(s) then return false,'Ação indisponível.' end
    local ok,msg=gear.action(s,action,id,log)
    if ok and action=='repair' then advance(s,2) end
    return ok,msg
end
function M.storyAction(s,choice)
    if s.dead==1 or s.pending~=0 then return false,'Ação indisponível.' end
    local ok,msg=story.resolve(s,choice,log)
    if ok then advance(s,2) end
    return ok,msg
end
function M.animalAction(s,action,id)
    if s.dead==1 or s.pending~=0 or story.pending(s) then return false,'Ação indisponível.' end
    if s.energy<15 then return false,'Você precisa descansar.' end
    if s.settlement.founded==1 and not politics.isLeader(s) then return false,'A administração pertence ao líder eleito.' end
    local ok,msg=animals.action(s,action,id,log)
    if ok then advance(s,action=='pen' and 4 or 2) end
    return ok,msg
end
function M.farmAction(s,id)
    if s.dead==1 or s.pending~=0 or story.pending(s) then return false,'Ação indisponível.' end
    if s.settlement.founded==1 and not politics.isLeader(s) then return false,'A administração pertence ao líder eleito.' end
    if s.energy<15 then return false,'Você precisa descansar.' end
    local ok,msg=farm.upgrade(s,id,log)
    if ok then
        advance(s,4)
        if s.dead==0 then award(s,15) end
    end
    return ok,msg
end
function M.politicsAction(s,action,value)
    if s.dead==1 or s.pending~=0 or story.pending(s) then return false,'Ação indisponível.' end
    local ok,msg=politics.action(s,action,value,log)
    if ok then advance(s,2) end
    return ok,msg
end
function M.settlementAction(s,action,id,value)
    if s.dead==1 or s.pending~=0 or story.pending(s) then return false,'Ação indisponível.' end
    if s.energy<15 then return false,'Você precisa descansar.' end
    if s.settlement.founded==1 and not politics.isLeader(s) then return false,'A administração pertence ao líder eleito.' end
    local ok,msg=settlement.action(s,action,id,value,log)
    if ok then
        politics.start(s)
        local hours=(action=='found' or action=='housing' or action=='defense') and 4 or action=='recruit' and 3 or 1
        advance(s,hours)
    end
    return ok,msg
end
function M.territoryAction(s,id,action)
    if s.dead==1 or s.pending~=0 or story.pending(s) then return false,'Ação indisponível.' end
    if s.energy<15 then return false,'Você precisa descansar.' end
    if s.settlement.founded==1 and not politics.isLeader(s) and (action=='steward' or action=='release') then return false,'Somente o líder eleito pode administrar territórios.' end
    local ok,msg=territory.action(s,id,action,log)
    if ok then advance(s,3) end
    return ok,msg
end
function M.vehicleAction(s,action,id)
    if s.dead==1 or s.pending~=0 or story.pending(s) then return false,'Ação indisponível.' end
    if action~='select' and s.energy<15 then return false,'Você precisa descansar.' end
    local ok,msg=transport.action(s,action,id,log)
    if ok and action~='select' then advance(s,action=='recover' and 4 or 2) end
    return ok,msg
end
function M.travel(s,id)
    if s.dead==1 or s.pending~=0 or story.pending(s) then return false,'Ação indisponível.' end
    if s.energy<20 then return false,'Você precisa descansar.' end
    local trip,msg=transport.depart(s,id)
    if not trip then return false,msg end
    if roll(math.max(5,trip.risk-s.skill)) then
        local result=gear.encounter(s,log)
        stat(s,'health',-result.damage)
        if result.infected and s.infected==0 then s.infected=1; log(s,'Você foi infectado durante a viagem.') end
    end
    advance(s,trip.hours,trip.fuel==0)
    if s.dead==0 then
        transport.arrive(s,id,trip,log)
        award(s,15)
    end
    return true
end
function M.routeAction(s,id,action)
    if s.dead==1 or s.pending~=0 or story.pending(s) then return false,'Ação indisponível.' end
    if not politics.isLeader(s) then return false,'Somente o líder pode administrar rotas.' end
    if s.energy<15 then return false,'Você precisa descansar.' end
    local ok,msg=routes.action(s,id,action,log)
    if ok then advance(s,2) end
    return ok,msg
end
function M.factionAction(s,id,action)
    if s.dead==1 or s.pending~=0 or story.pending(s) then return false,'Ação indisponível.' end
    if s.energy<15 then return false,'Você precisa descansar.' end
    if s.settlement.founded==1 and not politics.isLeader(s) and (action=='pact' or action=='withdraw') then return false,'Somente o líder eleito pode firmar alianças.' end
    local ok,msg=factions.action(s,id,action,log)
    if ok then advance(s,3) end
    return ok,msg
end
function M.tradeAction(s,give,take,qty)
    if s.dead==1 or s.pending~=0 or story.pending(s) then return false,'Ação indisponível.' end
    local ok,msg=trade.exchange(s,give,take,qty,log)
    if ok then advance(s,1) end
    return ok,msg
end
function M.fastForward(s,days,stopTrade,stopTerritory)
    local result,msg=routine.run(s,days,advance,stopTrade,stopTerritory)
    if not result then return nil,msg end
    if result.hours>0 then
        log(s,'Rotina: '..result.hours..' h, '..result.food..' alimentos e '..result.water..' águas para você (inclui '..result.washes..' banhos). '..result.reason)
    end
    return result
end
M.actions={
    {'market','Mercado','Buscar comida e água'}, {'pharmacy','Farmácia','Buscar medicamentos'},
    {'house','Casas','Buscar materiais e suprimentos'}, {'eat','Comer','Consumir 1 alimento'},
    {'drink','Beber','Consumir 1 água'}, {'sleep','Dormir','Recuperar energia (8h)'},
    {'heal','Tratar ferimentos','Consumir 1 medicamento'}, {'build','Reforçar abrigo','Consumir 3 materiais'},
    {'talk','Conversar','Interagir com um morador'}, {'train','Treinar','Melhorar sobrevivência'},
}
local function explore(s,kind)
    if s.energy<12 then return false,'Você precisa descansar.' end
    local danger=clamp(38-s.skill*3-s.shelter-(attr(s,'agility')-3)*2,12,40)
    if roll(danger) then
        local result=gear.encounter(s,log)
        stat(s,'health',-result.damage)
        if result.damage>0 then stat(s,'morale',-8) end
        if result.infected and s.infected==0 then s.infected=1; log(s,'Uma mordida deixou você infectado.') end
        if s.health<=0 then advance(s,4,true); return true end
    end
    if kind=='market' then
        local f,w=math.random(1,4),math.random(1,4); s.food=s.food+f; s.water=s.water+w
        log(s,'Mercado: +'..f..' alimento, +'..w..' água.')
    elseif kind=='pharmacy' then
        local m=math.random(0,2)+(attr(s,'intellect')>=7 and 1 or 0); s.medicine=s.medicine+m; log(s,'Farmácia: +'..m..' medicamento.')
    else
        local m=math.random(1,3); s.materials=s.materials+m; s.food=s.food+1; log(s,'Casas: +'..m..' materiais, +1 alimento.')
    end
    gear.loot(s,kind,log)
    tech.loot(s,kind,log)
    if roll(35) and s.health>0 then people.meet(s) end
    advance(s,4,true); if s.dead==0 then award(s,12) end; return true
end
function M.act(s,id)
    people.init(s)
    if s.dead==1 then return false,'A partida terminou.' end
    if s.pending~=0 or story.pending(s) then return false,'Resolva o acontecimento primeiro.' end
    if id=='market' or id=='pharmacy' or id=='house' then return explore(s,id) end
    local h=1
    if id=='eat' then
        if s.food<1 then return false,'Sem alimento.' end
        s.food=s.food-1; stat(s,'hunger',35); log(s,'Você se alimentou.')
    elseif id=='drink' then
        if s.water<1 then return false,'Sem água.' end
        s.water=s.water-1; stat(s,'thirst',45); log(s,'Você bebeu água.')
    elseif id=='sleep' then
        h=8; stat(s,'morale',3); log(s,'Você descansou no abrigo.')
    elseif id=='heal' then
        if s.medicine<1 then return false,'Sem medicamentos.' end
        s.medicine=s.medicine-1; stat(s,'health',30+(attr(s,'intellect')-3)*2); log(s,'Você tratou os ferimentos. Isso não cura a infecção.')
    elseif id=='build' then
        if s.materials<3 then return false,'Materiais insuficientes.' end
        if s.shelter>=5 then return false,'Abrigo no nível máximo.' end
        s.materials=s.materials-3; s.shelter=s.shelter+1; h=4; log(s,'Você reforçou o abrigo.')
    elseif id=='talk' then
        for _,n in ipairs(s.people) do if n.status=='camp' then return M.interact(s,n.id,'talk') end end
        return false,'Você ainda está sozinho.'
    elseif id=='train' then
        if s.skill>=10 then return false,'Habilidade no nível máximo.' end
        if s.energy<15 then return false,'Você precisa descansar.' end
        s.skill=s.skill+1; h=4; log(s,'Você treinou técnicas de sobrevivência.')
    else return false,'Ação desconhecida.' end
    advance(s,h)
    if id=='sleep' and s.dead==0 then stat(s,'energy',70) end
    if s.dead==0 and (id=='train' or id=='build') then award(s,15) end
    return true
end
function M.interact(s,id,action)
    people.init(s)
    if s.dead==1 or s.pending~=0 or story.pending(s) then return false,'Interação indisponível.' end
    local ok,msg,mood=people.interact(s,id,action,log)
    if ok then
        local n=people.get(s,id)
        if action=='talk' and n then n.trust=clamp(n.trust+math.max(0,attr(s,'charisma')-3),0,100); people.sync(s) end
        stat(s,'morale',mood or 5); advance(s,2)
        if s.dead==0 and (not mood or mood>0) then award(s,5) end
    end
    return ok,msg
end
function M.familyAction(s,action,id)
    if s.dead==1 or s.pending~=0 or story.pending(s) then return false,'Ação indisponível.' end
    local ok,msg
    if action=='birth' or action=='adopt' then ok,msg=family.plan(s,action,log)
    else ok,msg=family.care(s,id,action,log) end
    if ok then advance(s,2) end
    return ok,msg
end
function M.choose(s,id)
    people.init(s)
    if s.dead==1 or s.pending~=1 then return false,'Nenhum encontro ativo.' end
    local ok,msg,remain=people.choose(s,id,log)
    if ok then
        stat(s,'morale',id=='invite' and 10 or id=='share' and 5 or 0)
        advance(s,1)
    end
    return ok,msg
end
local keys={'day','hour','age','health','hunger','thirst','energy','morale','food','water','medicine','materials','skill','shelter','trust','companion','infected','dead','pending'}
function M.encode(s)
    people.init(s)
    local out={'V25',s.origin}
    for _,k in ipairs(keys) do out[#out+1]=tostring(s[k]) end
    out[#out+1]=tostring(#s.people); out[#out+1]=tostring(s.encounter)
    for _,n in ipairs(s.people) do out[#out+1]=people.encode(n) end
    out[#out+1]=character.encode(s.character)
    for _,v in ipairs(family.encode(s)) do out[#out+1]=v end
    out[#out+1]=farm.encode(s.farm)
    for _,v in ipairs(legacy.encode(s)) do out[#out+1]=v end
    out[#out+1]=trade.encode(s.trade)
    for _,v in ipairs(factions.encode(s)) do out[#out+1]=v end
    out[#out+1]=settlement.encode(s)
    for _,v in ipairs(territory.encode(s)) do out[#out+1]=v end
    out[#out+1]=politics.encode(s.politics)
    out[#out+1]=animals.encode(s.animals)
    for _,v in ipairs(story.encode(s)) do out[#out+1]=v end
    out[#out+1]=gear.encode(s.gear)
    out[#out+1]=climate.encode(s.climate)
    out[#out+1]=tech.encode(s.tech)
    for _,v in ipairs(households.encode(s)) do out[#out+1]=v end
    for _,v in ipairs(economy.encode(s)) do out[#out+1]=v end
    for _,v in ipairs(school.encode(s)) do out[#out+1]=v end
    out[#out+1]=urban.encode(s.urban)
    out[#out+1]=routes.encode(s.routes)
    out[#out+1]=transport.encode(s.transport)
    out[#out+1]=sites.encode(s.sites)
    for _,v in ipairs(s.log) do out[#out+1]=v end
    return table.concat(out,'\n')
end
function M.decode(str)
    if type(str)~='string' then return nil end
    local lines={}; for v in str:gmatch('[^\n]+') do lines[#lines+1]=v end
    if lines[1]~='V1' and lines[1]~='V2' and lines[1]~='V3' and lines[1]~='V4' and lines[1]~='V5' and lines[1]~='V6' and lines[1]~='V7' and lines[1]~='V8' and lines[1]~='V9' and lines[1]~='V10' and lines[1]~='V11' and lines[1]~='V12' and lines[1]~='V13' and lines[1]~='V14' and lines[1]~='V15' and lines[1]~='V16' and lines[1]~='V17' and lines[1]~='V18' and lines[1]~='V19' and lines[1]~='V20' and lines[1]~='V21' and lines[1]~='V22' and lines[1]~='V23' and lines[1]~='V24' and lines[1]~='V25' then return nil end
    local s={origin=lines[2],log={}}
    local valid=false; for _,o in ipairs(M.origins) do if s.origin==o.name then valid=true end end
    if (lines[1]=='V7' or lines[1]=='V8' or lines[1]=='V9' or lines[1]=='V10' or lines[1]=='V11' or lines[1]=='V12' or lines[1]=='V13' or lines[1]=='V14' or lines[1]=='V15' or lines[1]=='V16' or lines[1]=='V17' or lines[1]=='V18' or lines[1]=='V19' or lines[1]=='V20' or lines[1]=='V21' or lines[1]=='V22' or lines[1]=='V23' or lines[1]=='V24' or lines[1]=='V25') and (s.origin=='Nascido no apocalipse' or s.origin=='Sobrevivente do apocalipse') then valid=true end
    if not valid then return nil end
    for i,k in ipairs(keys) do local n=tonumber(lines[i+2]); if not n or n~=n or n<0 or n==math.huge then return nil end; s[k]=n end
    -- Reject invalid core fields before decoding dependent modules.
    if s.day<1 or s.day%1~=0 or s.day>1000000000 or s.hour%1~=0 or s.hour>=24 or s.age%1~=0 or s.age<18 or s.age>95 then return nil end
    for _,k in ipairs({'health','hunger','thirst','energy','morale','trust'}) do if s[k]>100 then return nil end end
    for _,k in ipairs({'food','water','medicine','materials'}) do if s[k]%1~=0 or s[k]>1000000000 then return nil end end
    if s.skill%1~=0 or s.skill<1 or s.skill>10 or s.shelter%1~=0 or s.shelter<1 or s.shelter>5 then return nil end
    for _,k in ipairs({'companion','infected','dead','pending'}) do if s[k]~=0 and s[k]~=1 then return nil end end
    local pos=#keys+3
    if lines[1]=='V2' or lines[1]=='V3' or lines[1]=='V4' or lines[1]=='V5' or lines[1]=='V6' or lines[1]=='V7' or lines[1]=='V8' or lines[1]=='V9' or lines[1]=='V10' or lines[1]=='V11' or lines[1]=='V12' or lines[1]=='V13' or lines[1]=='V14' or lines[1]=='V15' or lines[1]=='V16' or lines[1]=='V17' or lines[1]=='V18' or lines[1]=='V19' or lines[1]=='V20' or lines[1]=='V21' or lines[1]=='V22' or lines[1]=='V23' or lines[1]=='V24' or lines[1]=='V25' then
        local count,enc=tonumber(lines[pos]),tonumber(lines[pos+1]); pos=pos+2
        if not count or count<0 or count>((lines[1]=='V18' or lines[1]=='V19' or lines[1]=='V20' or lines[1]=='V21' or lines[1]=='V22' or lines[1]=='V23' or lines[1]=='V24' or lines[1]=='V25') and people.MAX_RECORDS or 40) or count%1~=0 or not enc or enc<0 or enc%1~=0 then return nil end
        s.people={}; s.encounter=enc
        for i=1,count do local n=people.decode(lines[pos]); if not n or n.id~=i then return nil end; s.people[i]=n; pos=pos+1 end
        local n=people.get(s,enc)
        if s.pending==1 and (not n or n.status~='away') then return nil end
        if s.pending==0 then s.encounter=0 end
        local partners=0
        for _,person in ipairs(s.people) do
            if person.since>s.day or person.lastProposal>s.day then return nil end
            if person.status=='camp' and (person.romance==1 or person.romance==2) then partners=partners+1 end
        end
        if partners>1 or people.living(s.people)>people.MAX_LIVING then return nil end
        people.sync(s)
    else people.init(s) end
    if lines[1]=='V3' or lines[1]=='V4' or lines[1]=='V5' or lines[1]=='V6' or lines[1]=='V7' or lines[1]=='V8' or lines[1]=='V9' or lines[1]=='V10' or lines[1]=='V11' or lines[1]=='V12' or lines[1]=='V13' or lines[1]=='V14' or lines[1]=='V15' or lines[1]=='V16' or lines[1]=='V17' or lines[1]=='V18' or lines[1]=='V19' or lines[1]=='V20' or lines[1]=='V21' or lines[1]=='V22' or lines[1]=='V23' or lines[1]=='V24' or lines[1]=='V25' then
        s.character=character.decode(lines[pos]); pos=pos+1
        if not s.character then return nil end
    else s.character=character.make(s.origin) end
    if lines[1]=='V5' or lines[1]=='V6' or lines[1]=='V7' or lines[1]=='V8' or lines[1]=='V9' or lines[1]=='V10' or lines[1]=='V11' or lines[1]=='V12' or lines[1]=='V13' or lines[1]=='V14' or lines[1]=='V15' or lines[1]=='V16' or lines[1]=='V17' or lines[1]=='V18' or lines[1]=='V19' or lines[1]=='V20' or lines[1]=='V21' or lines[1]=='V22' or lines[1]=='V23' or lines[1]=='V24' or lines[1]=='V25' then
        s.family,pos=family.decode(s,lines,pos)
        if not s.family then return nil end
    else s.family=family.new() end
    if lines[1]=='V6' or lines[1]=='V7' or lines[1]=='V8' or lines[1]=='V9' or lines[1]=='V10' or lines[1]=='V11' or lines[1]=='V12' or lines[1]=='V13' or lines[1]=='V14' or lines[1]=='V15' or lines[1]=='V16' or lines[1]=='V17' or lines[1]=='V18' or lines[1]=='V19' or lines[1]=='V20' or lines[1]=='V21' or lines[1]=='V22' or lines[1]=='V23' or lines[1]=='V24' or lines[1]=='V25' then
        s.farm=farm.decode(lines[pos],s.shelter); pos=pos+1
        if not s.farm then return nil end
    else s.farm=farm.new() end
    if lines[1]=='V7' or lines[1]=='V8' or lines[1]=='V9' or lines[1]=='V10' or lines[1]=='V11' or lines[1]=='V12' or lines[1]=='V13' or lines[1]=='V14' or lines[1]=='V15' or lines[1]=='V16' or lines[1]=='V17' or lines[1]=='V18' or lines[1]=='V19' or lines[1]=='V20' or lines[1]=='V21' or lines[1]=='V22' or lines[1]=='V23' or lines[1]=='V24' or lines[1]=='V25' then
        s.legacy,pos=legacy.decode(s,lines,pos); if not s.legacy then return nil end
        if (s.legacy.current>0)~=(s.origin=='Nascido no apocalipse' or s.origin=='Sobrevivente do apocalipse') then return nil end
    else s.legacy=legacy.new() end
    if lines[1]=='V8' or lines[1]=='V9' or lines[1]=='V10' or lines[1]=='V11' or lines[1]=='V12' or lines[1]=='V13' or lines[1]=='V14' or lines[1]=='V15' or lines[1]=='V16' or lines[1]=='V17' or lines[1]=='V18' or lines[1]=='V19' or lines[1]=='V20' or lines[1]=='V21' or lines[1]=='V22' or lines[1]=='V23' or lines[1]=='V24' or lines[1]=='V25' then
        s.trade=trade.decode(lines[pos],s.day); pos=pos+1
        if not s.trade then return nil end
    else s.trade=trade.new(s.day) end
    if lines[1]=='V9' or lines[1]=='V10' or lines[1]=='V11' or lines[1]=='V12' or lines[1]=='V13' or lines[1]=='V14' or lines[1]=='V15' or lines[1]=='V16' or lines[1]=='V17' or lines[1]=='V18' or lines[1]=='V19' or lines[1]=='V20' or lines[1]=='V21' or lines[1]=='V22' or lines[1]=='V23' or lines[1]=='V24' or lines[1]=='V25' then
        s.factions,pos=factions.decode(lines,pos,s.day); if not s.factions then return nil end
    else s.factions=factions.new() end
    if lines[1]=='V10' or lines[1]=='V11' or lines[1]=='V12' or lines[1]=='V13' or lines[1]=='V14' or lines[1]=='V15' or lines[1]=='V16' or lines[1]=='V17' or lines[1]=='V18' or lines[1]=='V19' or lines[1]=='V20' or lines[1]=='V21' or lines[1]=='V22' or lines[1]=='V23' or lines[1]=='V24' or lines[1]=='V25' then
        s.settlement=settlement.decode(lines[pos],s); pos=pos+1
        if not s.settlement then return nil end
    else s.settlement=settlement.new() end
    if lines[1]=='V11' or lines[1]=='V12' or lines[1]=='V13' or lines[1]=='V14' or lines[1]=='V15' or lines[1]=='V16' or lines[1]=='V17' or lines[1]=='V18' or lines[1]=='V19' or lines[1]=='V20' or lines[1]=='V21' or lines[1]=='V22' or lines[1]=='V23' or lines[1]=='V24' or lines[1]=='V25' then
        s.territory,pos=territory.decode(lines,pos,s); if not s.territory then return nil end
    else s.territory=territory.new() end
    if lines[1]=='V12' or lines[1]=='V13' or lines[1]=='V14' or lines[1]=='V15' or lines[1]=='V16' or lines[1]=='V17' or lines[1]=='V18' or lines[1]=='V19' or lines[1]=='V20' or lines[1]=='V21' or lines[1]=='V22' or lines[1]=='V23' or lines[1]=='V24' or lines[1]=='V25' then
        s.politics=politics.decode(lines[pos],s,lines[1]~='V18' and lines[1]~='V19' and lines[1]~='V20' and lines[1]~='V21' and lines[1]~='V22' and lines[1]~='V23' and lines[1]~='V24' and lines[1]~='V25'); pos=pos+1
        if not s.politics then return nil end
    else s.politics=politics.new(); politics.start(s) end
    if lines[1]=='V13' or lines[1]=='V14' or lines[1]=='V15' or lines[1]=='V16' or lines[1]=='V17' or lines[1]=='V18' or lines[1]=='V19' or lines[1]=='V20' or lines[1]=='V21' or lines[1]=='V22' or lines[1]=='V23' or lines[1]=='V24' or lines[1]=='V25' then
        s.animals=animals.decode(lines[pos],s); pos=pos+1
        if not s.animals then return nil end
    else s.animals=animals.new() end
    if lines[1]=='V14' or lines[1]=='V15' or lines[1]=='V16' or lines[1]=='V17' or lines[1]=='V18' or lines[1]=='V19' or lines[1]=='V20' or lines[1]=='V21' or lines[1]=='V22' or lines[1]=='V23' or lines[1]=='V24' or lines[1]=='V25' then
        s.story,pos=story.decode(lines,pos,s); if not s.story then return nil end
    else s.story=story.new(s.day) end
    if lines[1]=='V15' or lines[1]=='V16' or lines[1]=='V17' or lines[1]=='V18' or lines[1]=='V19' or lines[1]=='V20' or lines[1]=='V21' or lines[1]=='V22' or lines[1]=='V23' or lines[1]=='V24' or lines[1]=='V25' then
        s.gear=gear.decode(lines[pos]); pos=pos+1; if not s.gear then return nil end
    else s.gear=gear.new() end
    if lines[1]=='V16' or lines[1]=='V17' or lines[1]=='V18' or lines[1]=='V19' or lines[1]=='V20' or lines[1]=='V21' or lines[1]=='V22' or lines[1]=='V23' or lines[1]=='V24' or lines[1]=='V25' then
        s.climate=climate.decode(lines[pos]); pos=pos+1; if not s.climate then return nil end
    else s.climate=climate.new() end
    if lines[1]=='V17' or lines[1]=='V18' or lines[1]=='V19' or lines[1]=='V20' or lines[1]=='V21' or lines[1]=='V22' or lines[1]=='V23' or lines[1]=='V24' or lines[1]=='V25' then
        s.tech=tech.decode(lines[pos],s); pos=pos+1; if not s.tech then return nil end
    else s.tech=tech.new() end
    if lines[1]=='V19' or lines[1]=='V20' or lines[1]=='V21' or lines[1]=='V22' or lines[1]=='V23' or lines[1]=='V24' or lines[1]=='V25' then
        s.households,pos=households.decode(lines,pos,s); if not s.households then return nil end
    else s.households=households.new() end
    if lines[1]=='V20' or lines[1]=='V21' or lines[1]=='V22' or lines[1]=='V23' or lines[1]=='V24' or lines[1]=='V25' then
        s.economy,pos=economy.decode(lines,pos,s); if not s.economy then return nil end
    else s.economy=economy.new() end
    if lines[1]=='V21' or lines[1]=='V22' or lines[1]=='V23' or lines[1]=='V24' or lines[1]=='V25' then
        s.school,pos=school.decode(lines,pos,s); if not s.school then return nil end
    else s.school=school.new() end
    if lines[1]=='V22' or lines[1]=='V23' or lines[1]=='V24' or lines[1]=='V25' then
        s.urban=urban.decode(lines[pos],s); pos=pos+1; if not s.urban then return nil end
    else s.urban=urban.new() end
    if lines[1]=='V23' or lines[1]=='V24' or lines[1]=='V25' then
        s.routes=routes.decode(lines[pos],s); pos=pos+1; if not s.routes then return nil end
    else s.routes=routes.new() end
    if lines[1]=='V24' or lines[1]=='V25' then
        s.transport=transport.decode(lines[pos]); pos=pos+1; if not s.transport then return nil end
    else s.transport=transport.new() end
    if lines[1]=='V25' then
        s.sites=sites.decode(lines[pos]); pos=pos+1; if not s.sites then return nil end
    else s.sites=sites.new() end
    if family.occupied(s)>people.capacity(s) then return nil end
    for i=pos,math.min(#lines,pos+11) do s.log[#s.log+1]=lines[i] end
    return s
end
return M
