local T={}
local F=require('factions')
T.defs={
    {name='Campos do Vale',a=1,b=2,resource='food',label='Alimentos'},
    {name='Reservatório Antigo',a=2,b=3,resource='water',label='Água'},
    {name='Distrito Industrial',a=3,b=1,resource='materials',label='Materiais'}
}
local function clamp(n,a,b) return math.max(a,math.min(b,n)) end
local function int(n,a,b) return type(n)=='number' and n>=a and n<=b and n%1==0 end
function T.new()
    local out={events=0,regions={}}
    for i,d in ipairs(T.defs) do out.regions[i]={owner=d.a,tension=20,truce=0,lastAction=0,disputes=0} end
    return out
end
function T.ownerName(n)
    if n.owner==0 then return 'Sem administração' end
    if n.owner==4 then return 'Seu assentamento' end
    return F.defs[n.owner].name
end
function T.visible(s,id)
    local d=T.defs[id]
    return d and (s.factions[d.a].known==1 or s.factions[d.b].known==1)
end
local function event(s,id,message,log)
    if T.visible(s,id) then
        s.territory.events=s.territory.events+1
        log(s,T.defs[id].name..': '..message)
    end
end
local function strength(n)
    return n.defense*3+math.floor(n.population/6)+n.production
end
function T.daily(s,log)
    for i,d in ipairs(T.defs) do
        local n=s.territory.regions[i]
        local a,b=s.factions[d.a],s.factions[d.b]
        if n.owner==4 and (a.pact~=1 or b.pact~=1 or a.population==0 or b.population==0) then
            n.owner=a.population>0 and d.a or b.population>0 and d.b or 0
            n.tension=30; n.truce=s.day+14
            event(s,i,'o acordo de administração perdeu validade após a ruptura de uma aliança.',log)
        end
        if n.owner~=0 and n.owner~=4 and s.factions[n.owner].population==0 then
            n.owner=0
            event(s,i,'a região ficou sem administração.',log)
        end
        if s.day>=n.truce and (s.day+i)%7==0 then
            if a.population>0 and b.population>0 and n.owner~=4 then
                local shortage=(a.food<a.population or b.food<b.population or a.water<a.population or b.water<b.population) and 8 or 0
                n.tension=clamp(n.tension+12+shortage,0,100)
                if n.tension>=80 then
                    local winner=strength(a)>strength(b) and d.a or strength(b)>strength(a) and d.b or (n.owner==d.b and d.b or d.a)
                    n.owner=winner; n.disputes=n.disputes+1; n.tension=35; n.truce=s.day+14
                    -- Abstract regional disruption: both settlements lose supplies, not individuals.
                    for _,f in ipairs({a,b}) do
                        f.food=math.max(0,f.food-4); f.water=math.max(0,f.water-4)
                    end
                    event(s,i,'uma disputa terminou sob controle de '..T.ownerName(n)..'.',log)
                end
            else
                n.tension=math.max(0,n.tension-10)
                if n.owner==0 then
                    if a.population>0 then n.owner=d.a elseif b.population>0 then n.owner=d.b end
                end
            end
        end
        if (s.day+i)%7==0 then
            if n.owner==4 then
                s[d.resource]=s[d.resource]+3
                log(s,d.name..' forneceu 3 unidades de '..d.label..'.')
            elseif n.owner>0 then
                local f=s.factions[n.owner]
                if d.resource=='materials' then f.food=math.min(f.population*8,f.food+1)
                else f[d.resource]=math.min(f.population*8,f[d.resource]+3) end
            end
        end
    end
end
function T.action(s,id,action,log)
    local d=T.defs[id]; local n=s.territory.regions[id]
    if not d or not n or not T.visible(s,id) then return false,'Região desconhecida.' end
    local a,b=s.factions[d.a],s.factions[d.b]
    if a.known~=1 or b.known~=1 then return false,'Estabeleça contato com ambas as comunidades.' end
    if n.lastAction==s.day then return false,'Já houve uma negociação nesta região hoje.' end
    if action=='mediate' then
        if a.population==0 or b.population==0 then return false,'Não existem duas comunidades para negociar.' end
        if n.owner==4 then return false,'Seu assentamento administra esta região.' end
        if n.tension<20 then return false,'A tensão já está baixa.' end
        if a.reputation<20 or b.reputation<20 then return false,'Requer reputação 20 com as duas comunidades.' end
        if s.food<4 or s.water<4 then return false,'Requer 4 alimentos e 4 águas.' end
        s.food=s.food-4; s.water=s.water-4
        for _,f in ipairs({a,b}) do f.food=f.food+2; f.water=f.water+2; f.reputation=clamp(f.reputation+5,-100,100) end
        n.tension=math.max(0,n.tension-40); n.truce=math.max(n.truce,s.day+14)
        event(s,id,'mediação estabeleceu uma trégua.',log)
    elseif action=='steward' then
        if n.owner==4 then return false,'A região já é administrada por você.' end
        if s.settlement.founded~=1 or a.pact~=1 or b.pact~=1 or a.population==0 or b.population==0 then return false,'Requer assentamento próprio e aliança com ambas as comunidades.' end
        if n.tension>30 then return false,'Reduza a tensão para 30 ou menos.' end
        if s.materials<10 then return false,'Requer 10 materiais.' end
        s.materials=s.materials-10; n.owner=4; n.tension=0
        event(s,id,'a administração foi concedida ao seu assentamento.',log)
    elseif action=='release' then
        if n.owner~=4 then return false,'Você não administra esta região.' end
        n.owner=a.population>0 and d.a or b.population>0 and d.b or 0
        n.tension=20; n.truce=s.day+14
        event(s,id,'a administração foi devolvida.',log)
    else return false,'Ação desconhecida.' end
    n.lastAction=s.day
    return true
end
function T.encode(s)
    local out={tostring(s.territory.events)}
    for _,n in ipairs(s.territory.regions) do
        out[#out+1]=table.concat({n.owner,n.tension,n.truce,n.lastAction,n.disputes},'|')
    end
    return out
end
function T.decode(lines,pos,s)
    local events=tonumber(lines[pos])
    if not int(events,0,1000000000) then return nil end
    local out={events=events,regions={}}; pos=pos+1
    for i,d in ipairs(T.defs) do
        local a,b,c,e,f=(lines[pos] or ''):match('^(%d+)|(%d+)|(%d+)|(%d+)|(%d+)$')
        a,b,c,e,f=tonumber(a),tonumber(b),tonumber(c),tonumber(e),tonumber(f)
        if not int(a,0,4) or (a~=0 and a~=4 and a~=d.a and a~=d.b) or (a==4 and s.settlement.founded~=1) or not int(b,0,100) or not int(c,0,s.day+14) or not int(e,0,s.day) or not int(f,0,1000000000) then return nil end
        out.regions[i]={owner=a,tension=b,truce=c,lastAction=e,disputes=f}; pos=pos+1
    end
    return out,pos
end
return T
