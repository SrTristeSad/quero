local R={}
local function clamp(n) return math.max(0,math.min(100,n)) end
local function household(s)
    local count=0
    for _,n in ipairs(s.people) do if n.status=='camp' then count=count+1 end end
    for _,c in ipairs(s.family.children) do if c.health>0 and c.promoted~=1 then count=count+1 end end
    if s.family.pending and s.family.pending.mode=='birth' then count=count+1 end
    return count
end
local function snapshot(s)
    local a={people={},children={},pending=s.family.pending,health=s.health}
    for i,n in ipairs(s.people) do a.people[i]={status=n.status,romance=n.romance,health=n.health} end
    for i,c in ipairs(s.family.children) do a.children[i]=c.health end
    return a
end
local function changed(s,a)
    if s.dead==1 then return 'O personagem morreu.' end
    if s.pending~=0 then return 'Um encontro exige sua decisão.' end
    if s.story and s.story.active~=0 then return 'Um acontecimento exige sua decisão.' end
    if s.infected==1 then return 'A infecção exige atenção.' end
    if s.health<a.health then return 'Sua saúde diminuiu.' end
    if #s.family.children>#a.children then return 'Um novo filho chegou ao abrigo.' end
    if a.pending and not s.family.pending then return 'O planejamento familiar foi interrompido.' end
    for i,n in ipairs(s.people) do
        local before=a.people[i]
        if before and ((n.status~=before.status and (n.status=='camp' or before.status=='camp')) or n.romance~=before.romance) then return 'A situação de '..n.name..' mudou.' end
        if before and n.status=='camp' and n.health<before.health then return n.name..' perdeu saúde.' end
    end
    for i,c in ipairs(s.family.children) do
        if a.children[i] and c.health<a.children[i] then return c.name..' precisa de cuidados.' end
    end
    if a.pending and s.family.pending and s.family.pending.health<a.pendingHealth then return 'A gestação precisa de atenção.' end
end
function R.run(s,days,advance,stopTrade,stopTerritory)
    if type(days)~='number' or days%1~=0 or days<1 or days>365 then return nil,'Escolha entre 1 e 365 dias.' end
    if s.dead==1 or s.pending~=0 or (s.story and s.story.active~=0) then return nil,'Resolva a situação atual antes de avançar.' end
    local result={hours=0,food=0,water=0,washes=0,reason='Período concluído.'}
    local target=days*24
    while result.hours<target do
        if s.infected==1 or s.health<50 then result.reason='Sua saúde exige atenção.'; break end
        local reserve=household(s)
        local eat=s.hunger<=60
        local drink=s.thirst<=55
        local wash=s.climate and s.climate.hygiene<=45
        if s.food<reserve+(eat and 1 or 0) or s.water<reserve+(drink and 1 or 0)+(wash and 1 or 0) then
            result.reason='Suprimentos insuficientes para manter a rotina e a família.'; break
        end
        local before=snapshot(s)
        local visits=s.trade and s.trade.visits or 0
        local raids=s.settlement and s.settlement.raids or 0
        local regional=s.territory and s.territory.events or 0
        local routeEvents=s.routes and s.routes.events or 0
        local political=s.politics and s.politics.events or 0
        local livestock=s.animals and s.animals.events or 0
        local outages=s.tech and s.tech.outages or 0
        local householdEvents=s.households and s.households.events or 0
        before.pendingHealth=s.family.pending and s.family.pending.health or 0
        if eat then s.food=s.food-1; s.hunger=clamp(s.hunger+35); result.food=result.food+1 end
        if drink then s.water=s.water-1; s.thirst=clamp(s.thirst+45); result.water=result.water+1 end
        if wash then
            s.water=s.water-1; s.climate.hygiene=100; result.water=result.water+1; result.washes=result.washes+1
        end
        local illness=s.climate and s.climate.illness or 0
        local sleeping=s.hour>=22 or s.hour<6 or s.energy<=25
        advance(s,1)
        if sleeping and s.dead==0 then s.energy=clamp(s.energy+9) end
        result.hours=result.hours+1
        local reason=changed(s,before)
        if reason then result.reason=reason; break end
        if s.climate and s.climate.illness>illness then result.reason='Você ficou doente.'; break end
        if s.settlement and s.settlement.raids>raids then result.reason='O assentamento enfrentou um ataque de infectados.'; break end
        if s.households and s.households.events>householdEvents then result.reason='Uma família do assentamento teve uma mudança importante.'; break end
        if s.tech and s.tech.outages>outages then result.reason='A rede elétrica ficou sem energia.'; break end
        if s.animals and s.animals.events>livestock then result.reason='Os animais precisam de suprimentos.'; break end
        if s.politics and s.politics.events>political then result.reason='A liderança ou a eleição do assentamento mudou.'; break end
        if stopTerritory and s.territory and s.territory.events>regional then result.reason='A situação territorial da região mudou.'; break end
        if stopTrade and s.routes and s.routes.events>routeEvents then result.reason='Uma rota comercial precisa de atenção.'; break end
        if stopTrade and s.trade and s.trade.visits>visits then result.reason='Uma caravana chegou ao abrigo.'; break end
    end
    return result
end
return R
