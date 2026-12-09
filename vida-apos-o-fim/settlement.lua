local S={}
local P=require('people')
local E=require('economy')
S.roles={'Livre','Agricultura','Captação','Oficina','Enfermaria','Vigia'}
S.policies={'Cooperativa','Reserva de emergência'}
local function int(n,a,b) return type(n)=='number' and n>=a and n<=b and n%1==0 end
function S.new() return {founded=0,housing=0,defense=0,policy=1,raids=0,assignments={}} end
function S.role(s,id) return s.settlement.assignments[id] or 1 end
function S.effectiveRole(s,id) return E.role(s,id) end
function S.guard(s)
    local count=0
    for _,n in ipairs(s.people) do
        if n.status=='camp' and n.age>=18 and n.health>=30 and S.effectiveRole(s,n.id)==6 and not (s.school and s.school.taught==s.day and s.school.lastTeacher==n.id) then count=count+1 end
    end
    return count
end
function S.action(s,action,id,value,log)
    local c=s.settlement
    if action=='found' then
        if c.founded==1 then return false,'Assentamento já fundado.' end
        if s.shelter<3 or P.count(s)<2 or s.materials<8 then return false,'Requer abrigo nível 3, dois moradores e 8 materiais.' end
        s.materials=s.materials-8; c.founded=1
        log(s,'Seu abrigo tornou-se um assentamento organizado.')
    elseif c.founded~=1 then return false,'Funde o assentamento primeiro.'
    elseif action=='housing' then
        if c.housing>=5 then return false,'Limite de moradias atingido.' end
        local cost=5+2*c.housing
        if s.materials<cost then return false,'Materiais insuficientes.' end
        s.materials=s.materials-cost; c.housing=c.housing+1
        log(s,'Novas moradias: +2 vagas.')
    elseif action=='defense' then
        if c.defense>=5 then return false,'Defesas no nível máximo.' end
        local cost=4+c.defense
        if s.materials<cost then return false,'Materiais insuficientes.' end
        s.materials=s.materials-cost; c.defense=c.defense+1
        log(s,'Defesas ampliadas para nível '..c.defense..'.')
    elseif action=='assign' then
        local n=P.get(s,id)
        if not n or n.status~='camp' or n.age<18 or not int(value,1,#S.roles) then return false,'Morador ou função indisponível.' end
        if S.role(s,id)==value then return false,'Função já atribuída.' end
        c.assignments[id]=value
        log(s,n.name..' agora trabalha em: '..S.roles[value]..'.')
    elseif action=='policy' then
        if not int(value,1,#S.policies) or c.policy==value then return false,'Regra inválida ou já ativa.' end
        c.policy=value
        log(s,'Regra do assentamento: '..S.policies[value]..'.')
    elseif action=='recruit' then
        if require('family').occupied(s)>=P.capacity(s) then return false,'Não há vagas para novos moradores.' end
        if not P.meet(s) then return false,'Nenhum sobrevivente disponível.' end
        log(s,'Um sobrevivente respondeu ao seu chamado.')
    else return false,'Ação desconhecida.' end
    return true
end
-- Called once per fed, healthy resident, instead of spontaneous professional work.
function S.work(s,n,log)
    local c=s.settlement
    if not c or c.founded~=1 or n.age<18 or n.health<30 then return false end
    local role=S.effectiveRole(s,n.id)
    if role==1 then return false end
    if c.policy==2 and (s.food<=2 or s.water<=2) and role~=2 and role~=3 then
        log(s,n.name..' suspendeu sua tarefa devido à reserva de emergência.')
        return true
    end
    local bonus=E.rank(E.get(s,n.id),role)>=3 and 1 or 0
    if role==2 then
        local amount=((n.job=='Agricultor' or n.job=='Cozinheiro') and 3 or 2)+bonus
        s.food=s.food+amount; log(s,n.name..' produziu '..amount..' alimentos.')
    elseif role==3 then
        s.water=s.water+3+bonus; log(s,n.name..' coletou '..(3+bonus)..' águas.')
    elseif role==4 then
        local amount=(n.job=='Mecânico' and 2 or 1)+bonus
        s.materials=s.materials+amount; log(s,n.name..' recuperou materiais.')
    elseif role==5 then
        if s.day%3==0 then s.medicine=s.medicine+1; log(s,n.name..' recuperou um medicamento.') end
    end
    E.record(s,n,role,log)
    return true
end
function S.daily(s,log)
    local c=s.settlement
    if c.founded~=1 then return end
    for id,_ in pairs(c.assignments) do
        local n=P.get(s,id)
        if not n or n.status~='camp' then c.assignments[id]=nil end
    end
    if s.day%14==0 then
        c.raids=c.raids+1
        local strength=c.defense+S.guard(s)*2
        if strength>=4 then log(s,'Os vigias repeliram um ataque de infectados.')
        else
            local loss=require('urban').raidLoss(s,4-strength)
            s.food=math.max(0,s.food-loss); s.materials=math.max(0,s.materials-loss)
            log(s,'Ataque de infectados: perda de até '..loss..' alimentos e materiais.')
        end
    end
end
function S.encode(s)
    local c=s.settlement
    local row={c.founded,c.housing,c.defense,c.policy,c.raids}
    for i=1,#s.people do row[#row+1]=S.role(s,i) end
    return table.concat(row,'|')
end
function S.decode(line,s)
    local a={}
    if line then for v in line:gmatch('[^|]+') do a[#a+1]=tonumber(v) end end
    if #a~=5+#s.people then return nil end
    if not int(a[1],0,1) or not int(a[2],0,5) or not int(a[3],0,5) or not int(a[4],1,2) or not int(a[5],0,1000000000) then return nil end
    if a[1]==0 and (a[2]~=0 or a[3]~=0 or a[4]~=1 or a[5]~=0) then return nil end
    local c={founded=a[1],housing=a[2],defense=a[3],policy=a[4],raids=a[5],assignments={}}
    for i=1,#s.people do
        local role=a[5+i]
        if not int(role,1,#S.roles) or (c.founded==0 and role~=1) then return nil end
        if role~=1 then c.assignments[i]=role end
    end
    return c
end
return S
