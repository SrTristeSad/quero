local L={}
local P=require('people')
local F=require('family')
local C=require('character')
local function integer(v,a,b) return type(v)=='number' and v>=a and v<=b and v%1==0 end
function L.new() return {history={},current=0} end
function L.generation(s) return #s.legacy.history+1 end
function L.eligible(s,c)
    return c and s.dead==1 and #s.legacy.history<1000 and c.health>0 and c.promoted~=1
        and (c.generation or 1)==L.generation(s) and F.age(s,c)>=18
end
function L.candidates(s)
    local result={}
    for _,c in ipairs(s.family.children) do if L.eligible(s,c) then result[#result+1]=c end end
    return result
end
function L.succeed(s,id,log)
    local c=F.get(s,id)
    if not L.eligible(s,c) then return false,'É necessário um filho adulto e vivo após a morte do protagonista.' end
    local history=s.legacy.history
    history[#history+1]={name=s.character.name,age=s.age,day=s.day}
    local q={name=c.name,identity=1,xp=0,level=1,points=0,attrs={}}
    for _,a in ipairs(C.attributes) do q.attrs[a.id]=c.attrs[a.id] end
    -- Preserve resident identities and supplies, but not personal romantic ties.
    for _,n in ipairs(s.people) do
        if n.romance==1 or n.romance==2 then n.kin=1 end
        n.romance=0; n.affinity=0; n.since=0; n.lastProposal=0
        n.bond=0
        if n.kin~=1 then n.trust=math.min(n.trust,50) end
    end
    for _,child in ipairs(s.family.children) do
        if child.parent>0 then
            local parent=P.get(s,child.parent)
            if parent then parent.kin=1; parent.trust=math.max(parent.trust,50) end
        end
    end
    c.promoted=1; s.legacy.current=c.id
    s.character=q; s.age=F.age(s,c); s.origin='Nascido no apocalipse'
    if c.mode=='adopt' then s.origin='Sobrevivente do apocalipse' end
    s.health=c.health; s.hunger=75; s.thirst=75; s.energy=80; s.morale=50
    s.skill=math.min(10,1+math.floor(c.education/12))
    s.dead=0; s.infected=0; s.pending=0; s.encounter=0
    s.family.pending=nil; s.family.lastPlan=0
    P.sync(s)
    log(s,c.name..' assumiu o legado da família. Geração '..L.generation(s)..'.')
    return true
end
function L.encode(s)
    local h=s.legacy.history
    local out={#h..'|'..s.legacy.current}
    for _,v in ipairs(h) do out[#out+1]=table.concat({v.name,v.age,v.day},'|') end
    return out
end
function L.decode(s,lines,pos)
    local a,b=(lines[pos] or ''):match('^(%d+)|(%d+)$')
    a,b=tonumber(a),tonumber(b)
    if not integer(a,0,1000) or not integer(b,0,#s.family.children) or ((a==0)~=(b==0)) then return nil end
    local l=L.new(); l.current=b; pos=pos+1
    local previous=0
    for i=1,a do
        local name,age,day=(lines[pos] or ''):match('^([^|]+)|(%d+)|(%d+)$')
        age,day=tonumber(age),tonumber(day)
        if not C.validName(name) or not integer(age,18,10000) or not integer(day,math.max(1,previous),s.day) then return nil end
        l.history[i]={name=name,age=age,day=day}; previous=day; pos=pos+1
    end
    local promoted=0
    for _,c in ipairs(s.family.children) do
        if c.generation>a+1 then return nil end
        if c.promoted==1 then
            promoted=promoted+1
            if c.generation>a then return nil end
        end
    end
    if promoted~=a then return nil end
    if b>0 then
        local c=F.get(s,b)
        if c.promoted~=1 or c.generation~=a or F.age(s,c)<18 or s.character.name~=c.name then return nil end
    end
    return l,pos
end
return L
