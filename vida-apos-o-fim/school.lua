local S={}
S.focus={'Agricultura','Captação','Oficina','Enfermaria','Vigia'}
function S.new()
    return {level=0,teacher=0,focus=1,knowledge=0,days=0,taught=0,lastTeacher=0,students={},active=0}
end
local function adult(n)
    return n and n.status=='camp' and n.age>=18 and n.health>=50
end
function S.cost(s) return 6+4*s.school.level end
function S.pupils(s)
    local out={}
    for _,n in ipairs(s.people) do
        if n.status=='camp' and n.health>=40 and n.age>=5 and n.age<18 then
            out[#out+1]={kind='npc',id=n.id,name=n.name,age=n.age}
        end
    end
    for _,c in ipairs(s.family.children) do
        local age=math.floor((s.day-c.born)/365)
        if c.health>=40 and c.promoted~=1 and age>=5 and age<18 then
            out[#out+1]={kind='family',id=c.id,name=c.name,age=age}
        end
    end
    return out
end
function S.capacity(s) return s.school.level*4 end
function S.teacher(s)
    local q=s.school
    if q.level==0 then return nil end
    local chosen=s.people[q.teacher]
    if adult(chosen) then return chosen end
    local best
    for _,n in ipairs(s.people) do
        if adult(n) and (not best or (n.job=='Professor' and best.job~='Professor')
            or ((n.job=='Professor')==(best.job=='Professor') and n.skill>best.skill)) then best=n end
    end
    return best
end
function S.action(s,id,value,log)
    local q=s.school
    if s.settlement.founded~=1 then return false,'Funde o assentamento primeiro.' end
    if id=='build' then
        if q.level>=3 then return false,'Escola no nível máximo.' end
        local cost=S.cost(s)
        if s.materials<cost then return false,'Materiais insuficientes.' end
        s.materials=s.materials-cost; q.level=q.level+1
        log(s,'Escola ampliada: '..S.capacity(s)..' vagas.')
    elseif q.level==0 then return false,'Construa a escola primeiro.'
    elseif id=='teacher' then
        if value~=0 and not adult(s.people[value]) then return false,'Professor indisponível.' end
        q.teacher=value
        log(s,'Professor: '..(value==0 and 'seleção automática' or s.people[value].name)..'.')
    elseif id=='focus' then
        if type(value)~='number' or value%1~=0 or value<1 or value>#S.focus then return false,'Formação inválida.' end
        q.focus=value
        log(s,'Formação escolhida: '..S.focus[value]..'.')
    else return false,'Ação desconhecida.' end
    return true
end
function S.prepare(s)
    if not s.school then return end
    local q=s.school
    q.active=0
    if q.teacher>0 and not adult(s.people[q.teacher]) then q.teacher=0 end
    if q.level==0 or s.settlement.founded~=1 or (s.day-1)%7>=5 or #S.pupils(s)==0 then return end
    local n=S.teacher(s)
    if n then q.active=n.id end
end
function S.teach(s,n)
    local q=s.school
    if not q or q.active~=n.id or q.taught==s.day or not adult(n) then return false end
    q.taught=s.day; q.lastTeacher=n.id
    return true
end
function S.daily(s,log)
    local q=s.school
    if q.teacher>0 and not adult(s.people[q.teacher]) then q.teacher=0 end
    if q.taught~=s.day or q.level==0 then return end
    local students=S.pupils(s)
    if #students==0 then return end
    q.days=math.min(1000000000,q.days+1)
    q.knowledge=math.min(100,q.knowledge+1)
    local gain=q.knowledge>=50 and 2 or 1
    local count=math.min(#students,S.capacity(s))
    local start=(q.days-1)*count
    for i=1,count do
        local p=students[(start+i-1)%#students+1]
        if p.kind=='family' then
            local c=s.family.children[p.id]
            c.education=math.min(100,c.education+gain)
        else
            local e=q.students[p.id]
            if not e then e={education=0,tracks={0,0,0,0,0}}; q.students[p.id]=e end
            e.education=math.min(100,e.education+gain)
            if p.age>=14 then e.tracks[q.focus]=math.min(20,e.tracks[q.focus]+1) end
        end
    end
    if q.days%30==0 then log(s,'A escola completou '..q.days..' dias de aulas.') end
end
function S.preference(s,id,role)
    local e=s.school and s.school.students[id]
    return e and role>=2 and math.floor(e.tracks[role-1]/5) or 0
end
function S.encode(s)
    local q=s.school
    local ids={}
    for id in pairs(q.students) do ids[#ids+1]=id end
    table.sort(ids)
    local out={table.concat({q.level,q.teacher,q.focus,q.knowledge,q.days,q.taught,q.lastTeacher,#ids},'|')}
    for _,id in ipairs(ids) do
        local e=q.students[id]
        local row={id,e.education}
        for _,v in ipairs(e.tracks) do row[#row+1]=v end
        out[#out+1]=table.concat(row,'|')
    end
    return out
end
local function row(line,count)
    local a={}
    for v in (line or ''):gmatch('[^|]+') do
        local n=tonumber(v)
        if not n or n%1~=0 or n<0 or n>1000000000 then return nil end
        a[#a+1]=n
    end
    if #a~=count then return nil end
    return a
end
function S.decode(lines,pos,s)
    local a=row(lines[pos],8)
    if not a or a[1]>3 or a[2]>#s.people or a[3]<1 or a[3]>5 or a[4]>100 or a[5]>s.day or a[6]>s.day or a[7]>#s.people or a[8]>#s.people or a[4]>a[5] or ((a[6]==0)~=(a[7]==0)) then return nil end
    if a[1]==0 and (a[2]~=0 or a[3]~=1 or a[4]~=0 or a[5]~=0 or a[6]~=0 or a[7]~=0 or a[8]~=0) then return nil end
    if a[1]>0 and s.settlement.founded~=1 then return nil end
    if a[2]>0 and not adult(s.people[a[2]]) then return nil end
    local q={level=a[1],teacher=a[2],focus=a[3],knowledge=a[4],days=a[5],taught=a[6],lastTeacher=a[7],students={},active=0}
    pos=pos+1
    local last=0
    for i=1,a[8] do
        local b=row(lines[pos],7); pos=pos+1
        if not b or b[1]<=last or b[1]>#s.people or b[2]>100 then return nil end
        local e={education=b[2],tracks={}}
        for j=3,7 do if b[j]>20 then return nil end; e.tracks[#e.tracks+1]=b[j] end
        q.students[b[1]]=e; last=b[1]
    end
    return q,pos
end
return S
