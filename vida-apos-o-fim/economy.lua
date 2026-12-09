local E={}
E.roles={'Livre','Agricultura','Captação','Oficina','Enfermaria','Vigia'}
local preferred={['Agricultor']=2,['Cozinheiro']=2,['Professor']=3,['Comerciante']=3,['Mecânico']=4,['Enfermeiro']=5}
function E.new() return {workers={}} end
function E.get(s,id)
    return s.economy and s.economy.workers[id]
end
function E.rank(w,role)
    local xp=w and w.xp[role-1] or 0
    return xp>=60 and 4 or xp>=30 and 3 or xp>=10 and 2 or 1
end
function E.role(s,id)
    local manual=s.settlement.assignments[id]
    if manual and manual~=1 then return manual end
    local w=E.get(s,id)
    return w and w.role or 1
end
local function adult(n) return n.status=='camp' and n.age>=18 and n.health>=30 end
local function worker(s,id)
    local w=E.get(s,id)
    if not w then
        w={role=1,credits=0,days=0,xp={0,0,0,0,0}}
        s.economy.workers[id]=w
    end
    return w
end
function E.plan(s)
    if s.settlement.founded~=1 then return end
    local counts={0,0,0,0,0,0}
    local adults,residents=0,0
    for _,n in ipairs(s.people) do
        if n.status=='camp' then residents=residents+1 end
        if adult(n) then adults=adults+1 end
    end
    if s.family then
        for _,c in ipairs(s.family.children) do
            if c.health>0 and c.promoted~=1 then residents=residents+1 end
        end
    end
    local need=residents+1
    for _,n in ipairs(s.people) do
        if adult(n) and (not s.school or s.school.active~=n.id) then
            local w=worker(s,n.id)
            local manual=s.settlement.assignments[n.id]
            if manual and manual~=1 then counts[manual]=counts[manual]+1
            elseif w.role>1 and s.day%7~=0 then counts[w.role]=counts[w.role]+1
            else w.role=1 end
        end
    end
    for _,n in ipairs(s.people) do
        if adult(n) and (not s.school or s.school.active~=n.id) then
            local w=worker(s,n.id)
            local manual=s.settlement.assignments[n.id]
            if (not manual or manual==1) and w.role==1 then
                local scores={0,4,4,2,1,1}
                if s.food<need*4 then scores[2]=scores[2]+5 end
                if s.water<need*4 then scores[3]=scores[3]+5 end
                if s.materials<10 then scores[4]=scores[4]+2 end
                if s.medicine<3 then scores[5]=scores[5]+2 end
                if adults>=4 and s.settlement.defense<4 then scores[6]=scores[6]+3 end
                local best,value=2,-math.huge
                for role=2,6 do
                    local score=scores[role]-counts[role]*4+(preferred[n.job]==role and 2 or 0)+(E.rank(w,role)-1)+(s.school and require('school').preference(s,n.id,role) or 0)
                    if score>value then best,value=role,score end
                end
                w.role=best; counts[best]=counts[best]+1
            end
        end
    end
end
function E.record(s,n,role,log)
    if not s.economy or not adult(n) or role<2 or role>6 then return end
    local w=worker(s,n.id)
    local before=E.rank(w,role)
    w.xp[role-1]=math.min(60,w.xp[role-1]+1)
    w.days=math.min(1000000000,w.days+1)
    w.credits=math.min(1000000,w.credits+2)
    if E.rank(w,role)>before then log(s,n.name..' melhorou sua experiência em '..E.roles[role]..'.') end
end
function E.teaching(s,n)
    if not s.economy or not adult(n) then return end
    local w=worker(s,n.id)
    w.days=math.min(1000000000,w.days+1)
    w.credits=math.min(1000000,w.credits+2)
end
function E.market(s,log)
    if s.settlement.founded~=1 or s.day%7~=0 then return end
    local reserve=1
    for _,n in ipairs(s.people) do if n.status=='camp' then reserve=reserve+1 end end
    if s.family then
        for _,c in ipairs(s.family.children) do if c.health>0 and c.promoted~=1 then reserve=reserve+1 end end
        if s.family.pending and s.family.pending.mode=='birth' then reserve=reserve+1 end
    end
    reserve=reserve*7
    for _,n in ipairs(s.people) do
        local w=E.get(s,n.id)
        if adult(n) and w and w.credits>=4 and n.food<7 and n.water<7 and s.food>reserve and s.water>reserve then
            s.food=s.food-1; s.water=s.water-1
            n.food=n.food+1; n.water=n.water+1; w.credits=w.credits-4
            log(s,n.name..' comprou uma reserva pessoal de alimentos e água.')
        end
    end
end
function E.encode(s)
    local ids={}
    for id in pairs(s.economy.workers) do ids[#ids+1]=id end
    table.sort(ids)
    local out={tostring(#ids)}
    for _,id in ipairs(ids) do
        local w=s.economy.workers[id]
        local row={id,w.role,w.credits,w.days}
        for _,xp in ipairs(w.xp) do row[#row+1]=xp end
        out[#out+1]=table.concat(row,'|')
    end
    return out
end
function E.decode(lines,pos,s)
    local count=tonumber(lines[pos])
    if not count or count%1~=0 or count<0 or count>#s.people then return nil end
    local e=E.new(); pos=pos+1
    local previous=0
    for i=1,count do
        local row={}
        for v in (lines[pos] or ''):gmatch('[^|]+') do
            local n=tonumber(v)
            if not n or n%1~=0 or n<0 or n>1000000000 then return nil end
            row[#row+1]=n
        end
        pos=pos+1
        if #row~=9 or row[1]<=previous or row[1]>#s.people or row[2]<1 or row[2]>6 or row[3]>1000000 then return nil end
        if s.people[row[1]].age<18 then return nil end
        local xp,total={},0
        for j=5,9 do if row[j]>60 then return nil end; xp[#xp+1]=row[j]; total=total+row[j] end
        if total>row[4] or row[3]>row[4]*2 then return nil end
        e.workers[row[1]]={role=row[2],credits=row[3],days=row[4],xp=xp}
        previous=row[1]
    end
    return e,pos
end
return E
