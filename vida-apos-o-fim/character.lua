local C={}
C.attributes={{id='strength',label='Força',description='Reduz danos em ataques.'},{id='agility',label='Agilidade',description='Reduz risco em expedições.'},{id='intellect',label='Inteligência',description='Melhora tratamento e busca de remédios.'},{id='charisma',label='Carisma',description='Melhora confiança nas conversas.'},{id='endurance',label='Resistência',description='Reduz gasto de energia.'}}
C.roles={
    ['Mecânico']={strength=2,agility=1,intellect=1,charisma=0,endurance=1},
    ['Enfermeiro']={strength=0,agility=1,intellect=3,charisma=1,endurance=0},
    ['Estudante']={strength=0,agility=2,intellect=1,charisma=1,endurance=1},
}
C.identities={'Não definido','Masculino','Feminino','Outro'}
local function integer(v,a,b) return type(v)=='number' and v>=a and v<=b and v%1==0 end
function C.validName(v)
    return type(v)=='string' and #v>=1 and #v<=48 and not v:find('[%c|]') and v:match('%S')~=nil
end
function C.draft(origin)
    local d={name='Sobrevivente',age=28,identity=1,points=5,attrs={}}
    for _,a in ipairs(C.attributes) do d.attrs[a.id]=3 end
    return d
end
function C.allocate(d,id,delta)
    local v=d.attrs[id]
    if not v or (delta~=1 and delta~=-1) then return false end
    if v+delta<1 or v+delta>8 or d.points-delta<0 then return false end
    d.attrs[id]=v+delta; d.points=d.points-delta; return true
end
function C.validate(d)
    if type(d)~='table' or not C.validName(d.name) or not integer(d.age,18,65) or not integer(d.identity,1,#C.identities) or type(d.attrs)~='table' then return false end
    local sum=0
    for _,a in ipairs(C.attributes) do local n=d.attrs[a.id]; if not integer(n,1,8) then return false end; sum=sum+n end
    return sum<=20
end
function C.make(origin,d)
    d=d or C.draft(origin)
    if not C.validate(d) then return nil end
    local q={name=d.name,identity=d.identity,xp=0,level=1,points=0,attrs={}}
    local bonus=C.roles[origin] or {}
    for _,a in ipairs(C.attributes) do q.attrs[a.id]=math.min(10,d.attrs[a.id]+(bonus[a.id] or 0)) end
    return q
end
function C.gain(q,amount)
    q.xp=q.xp+amount
    local leveled=false
    while q.xp>=q.level*40 do
        q.xp=q.xp-q.level*40; q.level=q.level+1; q.points=q.points+1; leveled=true
    end
    return leveled
end
function C.upgrade(q,id)
    local n=q.attrs[id]
    if not n or n>=10 or q.points<1 then return false end
    q.attrs[id]=n+1; q.points=q.points-1; return true
end
function C.encode(q)
    local out={q.name,q.identity,q.xp,q.level,q.points}
    for _,a in ipairs(C.attributes) do out[#out+1]=q.attrs[a.id] end
    return table.concat(out,'|')
end
function C.decode(line)
    if not line then return nil end
    local t={}; for v in line:gmatch('[^|]+') do t[#t+1]=v end
    if #t~=10 or not C.validName(t[1]) then return nil end
    local q={name=t[1],identity=tonumber(t[2]),xp=tonumber(t[3]),level=tonumber(t[4]),points=tonumber(t[5]),attrs={}}
    if not integer(q.identity,1,#C.identities) or not integer(q.level,1,1000000) or not integer(q.xp,0,q.level*40-1) or not integer(q.points,0,q.level-1) then return nil end
    for i,a in ipairs(C.attributes) do local v=tonumber(t[i+5]); if not integer(v,1,10) then return nil end; q.attrs[a.id]=v end
    return q
end
return C
