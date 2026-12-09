local H={}
local P=require('people')
function H.new() return {pairs={},parents={},events=0} end
function H.partner(s,id)
    if not s.households then return nil end
    for _,q in ipairs(s.households.pairs) do
        if q.a==id then return q.b,q elseif q.b==id then return q.a,q end
    end
end
function H.reserved(s)
    local count=0
    if s.households then for _,q in ipairs(s.households.pairs) do if q.due>0 then count=count+1 end end end
    return count
end
local function ancestors(h,id)
    local seen,stack={}, {id}
    while #stack>0 do
        local x=table.remove(stack)
        if not seen[x] then
            seen[x]=true
            local p=h.parents[x]
            if p then stack[#stack+1]=p.a; stack[#stack+1]=p.b end
        end
    end
    return seen
end
function H.related(s,a,b)
    local one,two=ancestors(s.households,a),ancestors(s.households,b)
    for id in pairs(one) do if two[id] then return true end end
    return false
end
function H.propagateKin(s)
    if not s.households then return end
    -- IDs increase at birth, so ancestors always precede descendants.
    for id,n in ipairs(s.people) do
        local p=s.households.parents[id]
        if p and (s.people[p.a].kin==1 or s.people[p.b].kin==1) then n.kin=1 end
    end
end
local function adult(n)
    return n and n.status=='camp' and n.age>=18 and n.health>0
end
local function eligible(s,n)
    return adult(n) and n.health>=60 and n.interest==1 and n.romance~=1 and n.romance~=2 and not H.partner(s,n.id)
end
local function event(s,log,msg)
    s.households.events=s.households.events+1; log(s,msg)
end
function H.daily(s,log,random)
    if not s.households or s.settlement.founded~=1 then return end
    random=random or math.random
    local h=s.households
    for i=#h.pairs,1,-1 do
        local q=h.pairs[i]; local a,b=P.get(s,q.a),P.get(s,q.b)
        if not adult(a) or not adult(b) then
            table.remove(h.pairs,i)
            event(s,log,'A união de '..a.name..' e '..b.name..' terminou.')
        elseif q.due>0 and s.day>=q.due then
            local child=P.spawnChild(s,a,b)
            if child then
                h.parents[child.id]={a=q.a,b=q.b,born=s.day}
                q.due=0; q.lastBirth=s.day
                event(s,log,child.name..' nasceu na família de '..a.name..' e '..b.name..'.')
            else q.due=s.day+1 end
        elseif q.due==0 and s.day%30==0 and s.day-q.since>=90 and (q.lastBirth==0 or s.day-q.lastBirth>=730)
            and a.age<=50 and b.age<=50 and a.health>=70 and b.health>=70
            and require('family').occupied(s)<P.capacity(s)
            and P.living(s.people)+H.reserved(s)<P.MAX_LIVING
            and #s.people+H.reserved(s)<P.MAX_RECORDS
            and s.food>=P.count(s)*7+7 and s.water>=P.count(s)*7+7 and random(100)<=20 then
            q.due=s.day+280
            event(s,log,a.name..' e '..b.name..' planejam aumentar a família.')
        end
    end
    if s.day%30~=0 then return end
    local candidates={}
    for _,n in ipairs(s.people) do if eligible(s,n) then candidates[#candidates+1]=n end end
    for i=1,#candidates do
        local a=candidates[i]
        if eligible(s,a) then
            for j=i+1,#candidates do
                local b=candidates[j]
                if eligible(s,b) and not H.related(s,a.id,b.id) and random(100)<=35 then
                    h.pairs[#h.pairs+1]={a=a.id,b=b.id,since=s.day,due=0,lastBirth=0}
                    event(s,log,a.name..' e '..b.name..' formaram uma união.')
                    break
                end
            end
        end
    end
end
function H.encode(s)
    local h=s.households
    local ids={}
    for id in pairs(h.parents) do ids[#ids+1]=id end
    table.sort(ids)
    local out={table.concat({h.events,#h.pairs,#ids},'|')}
    for _,q in ipairs(h.pairs) do out[#out+1]=table.concat({q.a,q.b,q.since,q.due,q.lastBirth},'|') end
    for _,id in ipairs(ids) do local q=h.parents[id]; out[#out+1]=table.concat({id,q.a,q.b,q.born},'|') end
    return out
end
local function ints(line,count)
    local out={}
    if not line or not line:match('^%d+[|%d]*$') then return nil end
    for v in line:gmatch('[^|]+') do local n=tonumber(v); if not n or n%1~=0 or n>1000000000 then return nil end; out[#out+1]=n end
    if #out~=count then return nil end
    return out
end
function H.decode(lines,pos,s)
    local header=ints(lines[pos],3)
    if not header or header[2]>20 or header[3]>#s.people then return nil end
    if s.settlement.founded~=1 and (header[2]>0 or header[3]>0) then return nil end
    local h=H.new(); h.events=header[1]; pos=pos+1
    local used={}
    for i=1,header[2] do
        local t=ints(lines[pos],5); pos=pos+1
        if not t then return nil end
        local a,b=P.get(s,t[1]),P.get(s,t[2])
        if not adult(a) or not adult(b) or a.id==b.id or used[a.id] or used[b.id]
            or a.romance==1 or a.romance==2 or b.romance==1 or b.romance==2
            or t[3]<1 or t[3]>s.day or t[4]>s.day+280 or (t[4]>0 and t[4]<=s.day)
            or t[5]>s.day then return nil end
        used[a.id]=true; used[b.id]=true
        h.pairs[i]={a=t[1],b=t[2],since=t[3],due=t[4],lastBirth=t[5]}
    end
    local previous=0
    for i=1,header[3] do
        local t=ints(lines[pos],4); pos=pos+1
        if not t or t[1]<=previous or t[1]>#s.people or t[2]<1 or t[3]<1 or t[2]>=t[1] or t[3]>=t[1] or t[2]==t[3] or t[4]<1 or t[4]>s.day then return nil end
        local n=s.people[t[1]]
        if n.status~='dead' and n.age~=math.floor((s.day-t[4])/365) then return nil end
        h.parents[t[1]]={a=t[2],b=t[3],born=t[4]}; previous=t[1]
    end
    for id,n in ipairs(s.people) do
        if n.age<18 and (not h.parents[id] or n.status=='away') then return nil end
    end
    for _,q in ipairs(h.pairs) do
        local one,two=ancestors(h,q.a),ancestors(h,q.b)
        for id in pairs(one) do if two[id] then return nil end end
    end
    return h,pos
end
return H
