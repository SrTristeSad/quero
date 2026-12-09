local G={}
local P=require('people')
local population=require('population')
G.COUNCIL=population.COUNCIL
local S=require('settlement')
local function clamp(v,a,b) return math.max(a,math.min(b,v)) end
local function int(v,a,b) return type(v)=='number' and v>=a and v<=b and v%1==0 end
-- 0 = jogador; IDs de NPCs são permanentes; COUNCIL é reservado.
function G.new()
    return {leader=0,approval=60,election=0,elections=0,lastMeeting=0,events=0,votes=0,total=0,law=1}
end
G.laws={'Assembleia aberta','Conselho de emergência'}
function G.isLeader(s) return s.politics.leader==0 end
function G.leaderName(s)
    local id=s.politics.leader
    if id==0 then return s.character.name end
    local n=P.get(s,id)
    return n and n.status=='camp' and n.name or 'Conselho provisório'
end
local function event(s,msg,log)
    s.politics.events=s.politics.events+1; log(s,msg)
end
function G.start(s)
    if s.settlement.founded==1 and s.politics.election==0 then s.politics.election=s.day+30 end
end
local function residents(s)
    local out={}
    for _,n in ipairs(s.people) do
        if n.status=='camp' and n.age>=18 and n.health>0 then out[#out+1]=n end
    end
    return out
end
function G.elect(s,log)
    local g=s.politics; local voters=residents(s)
    local rival=nil
    for _,n in ipairs(voters) do
        if not rival or n.skill>rival.skill or (n.skill==rival.skill and n.trust>rival.trust) then rival=n end
    end
    local votes=0
    for _,n in ipairs(voters) do
        local support=g.approval+(n.trust-50)*0.35+(s.character.attrs.charisma-3)*2
        if n.trait=='Pragmático' then support=support-8 end
        if support>=55 and s.dead==0 and s.health>0 then votes=votes+1 end
    end
    local old=g.leader
    if s.dead==1 or s.health<=0 then g.leader=rival and rival.id or G.COUNCIL
    elseif #voters==0 or votes*2>#voters or (votes*2==#voters and old==0) then g.leader=0
    else g.leader=rival and rival.id or G.COUNCIL end
    g.votes=votes; g.total=#voters; g.elections=g.elections+1; g.election=s.day+30
    event(s,'Eleição: '..votes..' de '..#voters..' moradores apoiaram você. Liderança: '..G.leaderName(s)..'.',log)
end
function G.daily(s,log)
    if s.settlement.founded~=1 then return end
    G.start(s)
    local g=s.politics; local voters=residents(s)
    local trust=0
    for _,n in ipairs(voters) do trust=trust+n.trust end
    local average=#voters>0 and trust/#voters or 50
    local needs=P.count(s)+require('family').count(s)+1
    local change=(s.food>=needs*3 and s.water>=needs*3) and 2 or (s.food<needs or s.water<needs) and -5 or -1
    if average<40 then change=change-2 elseif average>=75 then change=change+1 end
    if g.law==2 and s.food>=needs*3 and s.water>=needs*3 then change=change-2 end
    g.approval=clamp(g.approval+change,0,100)
    if g.leader~=0 and g.leader~=G.COUNCIL then
        local n=P.get(s,g.leader)
        if not n or n.status~='camp' or n.health<=0 then
            g.leader=G.COUNCIL; g.election=math.min(g.election,s.day+1)
            event(s,'O líder deixou o cargo. O conselho convocou uma eleição.',log)
        end
    end
    if g.leader==0 and g.approval<=15 and #voters>0 then g.election=math.min(g.election,s.day) end
    if s.day>=g.election then G.elect(s,log) end
end
function G.action(s,action,value,log)
    if s.settlement.founded~=1 then return false,'Funde o assentamento primeiro.' end
    G.start(s)
    local g=s.politics
    if action=='meeting' then
        if g.lastMeeting==s.day then return false,'Já houve uma reunião hoje.' end
        if P.count(s)==0 then return false,'Não há moradores para reunir.' end
        g.lastMeeting=s.day; g.approval=clamp(g.approval+4,0,100)
        log(s,'Você ouviu as necessidades dos moradores.')
    elseif action=='law' then
        if not G.isLeader(s) then return false,'Somente o líder pode alterar a regra.' end
        if not int(value,1,#G.laws) or value==g.law then return false,'Regra inválida ou já ativa.' end
        g.law=value
        log(s,'Regra política: '..G.laws[value]..'.')
    elseif action=='resign' then
        if not G.isLeader(s) then return false,'Você não ocupa a liderança.' end
        g.leader=G.COUNCIL; g.election=s.day+1
        event(s,'Você renunciou à liderança. Uma eleição foi convocada.',log)
    else return false,'Ação desconhecida.' end
    return true
end
function G.death(s,log)
    if s.settlement.founded==1 and G.isLeader(s) then
        s.politics.leader=G.COUNCIL; s.politics.election=s.day+1
        event(s,'O conselho assumiu a liderança provisória.',log)
    end
end
function G.succession(s,log)
    if s.settlement.founded~=1 then return end
    local g=s.politics
    if g.leader==0 then g.leader=G.COUNCIL end
    g.approval=50; g.election=s.day+1; g.lastMeeting=0
    event(s,'Uma nova eleição decidirá a liderança. O cargo não é hereditário.',log)
end
function G.encode(g)
    return table.concat({g.leader,g.approval,g.election,g.elections,g.lastMeeting,g.events,g.votes,g.total,g.law},'|')
end
function G.decode(line,s,legacy)
    local a={}
    for v in (line or ''):gmatch('[^|]+') do a[#a+1]=tonumber(v) end
    if #a~=9 then return nil end
    a[1]=population.leader(a[1],legacy)
    local limits={{0,G.COUNCIL},{0,100},{0,s.day+30},{0,1000000000},{0,s.day},{0,1000000000},{0,40},{0,40},{1,2}}
    for i,b in ipairs(limits) do if not int(a[i],b[1],b[2]) then return nil end end
    if a[7]>a[8] or (a[1]>0 and a[1]~=G.COUNCIL and not P.get(s,a[1])) then return nil end
    if s.settlement.founded==0 and (a[1]~=0 or a[3]~=0 or a[4]~=0 or a[9]~=1) then return nil end
    return {leader=a[1],approval=a[2],election=a[3],elections=a[4],lastMeeting=a[5],events=a[6],votes=a[7],total=a[8],law=a[9]}
end
return G
