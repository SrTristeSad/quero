local F={}
local C=require('character')
local P=require('people')
local function clamp(n,a,b) return math.max(a,math.min(b,n)) end
local function int(n,a,b) return type(n)=='number' and n>=a and n<=b and n%1==0 end
local names={'Alice','Nina','Sofia','Clara','Eva','Isabel','Leo','Noah','Gabriel','Arthur','Daniel','Samuel'}
function F.new() return {children={},pending=nil,lastPlan=0} end
function F.count(s)
    local count=0
    for _,c in ipairs(s.family.children) do if c.health>0 and c.promoted~=1 then count=count+1 end end
    return count
end
function F.age(s,c) return math.max(0,math.floor((s.day-c.born)/365)) end
function F.relation(s,c)
    local generation=s.legacy and #s.legacy.history+1 or 1
    if c.promoted==1 then return s.legacy and s.legacy.current==c.id and 'Protagonista atual' or 'Antecessor' end
    if (c.generation or 1)==generation then return 'Filho(a)' end
    if (c.generation or 1)==generation-1 then return 'Irmão/irmã' end
    return 'Familiar'
end
function F.occupied(s)
    return P.count(s)+F.count(s)+(s.family.pending and 1 or 0)+(s.households and require('households').reserved(s) or 0)
end
function F.plan(s,mode,log)
    if mode~='birth' and mode~='adopt' then return false,'Opção inválida.' end
    local n=P.activePartner(s)
    if not n or n.romance~=2 then return false,'É necessário ter uma união estável.' end
    if s.age<18 or n.age<18 then return false,'Apenas adultos podem planejar uma família.' end
    if s.family.pending then return false,'Já existe uma chegada planejada.' end
    if #s.family.children>=1000 then return false,'Limite de registros familiares atingido.' end
    if F.occupied(s)>=P.capacity(s) then return false,'Não há espaço no abrigo.' end
    if s.day-n.since<7 or n.trust<85 or n.affinity<80 then return false,'É preciso ter 7 dias de união, confiança 85 e afinidade 80.' end
    if s.health<60 or n.health<60 or s.infected==1 then return false,'A saúde de ambos deve estar estável.' end
    if s.food<5 or s.water<5 then return false,'Reserve pelo menos 5 alimentos e 5 águas.' end
    if s.family.lastPlan==s.day then return false,'Vocês já conversaram sobre isso hoje.' end
    s.family.lastPlan=s.day
    local chance=n.trait=='Reservado' and 65 or 85
    if math.random(100)>chance then
        log(s,n.name..' prefere esperar antes de ampliar a família.')
        return true,'A proposta foi adiada pelo parceiro.'
    end
    s.family.pending={parent=n.id,due=s.day+(mode=='birth' and 280 or 7),mode=mode,health=100}
    log(s,mode=='birth' and 'Vocês decidiram planejar um nascimento.' or 'Vocês decidiram acolher uma criança.')
    return true
end
local function makeChild(s,p)
    local n=P.get(s,p.parent)
    local c={id=#s.family.children+1,name=names[math.random(#names)],born=s.day,health=100,bond=50,education=0,parent=p.parent,mode=p.mode,attrs={},generation=s.legacy and #s.legacy.history+1 or 1,promoted=0}
    if p.mode=='adopt' then c.born=s.day-math.random(2,8)*365 end
    for i,a in ipairs(C.attributes) do
        local npc=clamp(2+n.skill+((n.id+i)%3)-1,1,10)
        local value=p.mode=='birth' and math.floor((s.character.attrs[a.id]+npc)/2+.5)+math.random(-1,1) or math.random(2,6)
        c.attrs[a.id]=clamp(value,1,10)
    end
    return c
end
function F.daily(s,log)
    for _,c in ipairs(s.family.children) do
        if c.health>0 and c.promoted~=1 then
            if s.food>0 and s.water>0 then
                s.food=s.food-1; s.water=s.water-1; c.health=clamp(c.health+2,0,100)
            else
                c.health=clamp(c.health-10,0,100); c.bond=clamp(c.bond-3,0,100)
                if c.health==0 then log(s,c.name..' não sobreviveu à falta de suprimentos.')
                else log(s,c.name..' precisa de suprimentos.') end
            end
            if c.health>0 and (s.day-c.born)%365==0 then
                if F.age(s,c)>=95 then c.health=0; log(s,c.name..' faleceu de velhice.')
                else log(s,c.name..' completou '..F.age(s,c)..' anos.') end
            end
        end
    end
    local p=s.family.pending
    if not p then return end
    local n=P.get(s,p.parent)
    if not n or n.status~='camp' or s.dead==1 then
        s.family.pending=nil; log(s,'O plano de ampliar a família foi interrompido.'); return
    end
    if p.mode=='birth' then
        if s.food>0 and s.water>0 then
            s.food=s.food-1; s.water=s.water-1; p.health=clamp(p.health+1,0,100)
        else p.health=clamp(p.health-5,0,100) end
        if p.health==0 then
            s.family.pending=nil; log(s,'A gestação não pôde prosseguir devido às condições do abrigo.'); return
        end
    end
    if s.day>=p.due then
        local c=makeChild(s,p)
        c.health=p.health
        s.family.children[#s.family.children+1]=c; s.family.pending=nil
        log(s,p.mode=='birth' and (c.name..' nasceu.') or (c.name..' chegou ao abrigo.'))
    end
end
function F.get(s,id) return s.family.children[id] end
function F.care(s,id,action,log)
    local c=F.get(s,id)
    if not c or c.health==0 or c.promoted==1 then return false,'Familiar indisponível.' end
    if action=='bond' then
        if c.bond==100 then return false,'Vínculo já está no máximo.' end
        c.bond=clamp(c.bond+8,0,100); log(s,'Você passou tempo com '..c.name..'.')
    elseif action=='heal' then
        if c.health>=100 then return false,'A saúde já está completa.' end
        if s.medicine<1 then return false,'Sem medicamentos.' end
        s.medicine=s.medicine-1; c.health=clamp(c.health+25,0,100); log(s,'Você cuidou de '..c.name..'.')
    elseif action=='teach' then
        if F.age(s,c)<5 then return false,'A criança ainda é muito nova para esse ensino.' end
        if c.education>=100 then return false,'Educação no máximo.' end
        c.education=clamp(c.education+5,0,100); log(s,'Você ensinou habilidades a '..c.name..'.')
    else return false,'Ação inválida.' end
    return true
end
function F.encode(s)
    local f=s.family; local p=f.pending
    local out={table.concat({#f.children,f.lastPlan,p and p.parent or 0,p and p.due or 0,p and p.mode or 'none',p and p.health or 0},'|')}
    for _,c in ipairs(f.children) do
        local row={c.id,c.name,c.born,c.health,c.bond,c.education,c.parent,c.mode}
        for _,a in ipairs(C.attributes) do row[#row+1]=c.attrs[a.id] end
        row[#row+1]=c.generation or 1; row[#row+1]=c.promoted or 0
        out[#out+1]=table.concat(row,'|')
    end
    return out
end
local function split(line)
    local a={}; if line then for v in line:gmatch('[^|]+') do a[#a+1]=v end end; return a
end
function F.decode(s,lines,pos)
    local t=split(lines[pos]); if #t~=6 then return nil end
    local count,last,parent,due,mode,health=tonumber(t[1]),tonumber(t[2]),tonumber(t[3]),tonumber(t[4]),t[5],tonumber(t[6])
    if not int(count,0,1000) or not int(last,0,s.day) or not int(parent,0,#s.people) or not int(due,0,s.day+280) or not int(health,0,100) then return nil end
    local f=F.new(); f.lastPlan=last
    if parent>0 then
        if (mode~='birth' and mode~='adopt') or due<=s.day or health==0 then return nil end
        f.pending={parent=parent,due=due,mode=mode,health=health}
    elseif mode~='none' or due~=0 or health~=0 then return nil end
    pos=pos+1
    for i=1,count do
        t=split(lines[pos]); pos=pos+1
        if (#t~=13 and #t~=15) or tonumber(t[1])~=i or not C.validName(t[2]) then return nil end
        local c={id=i,name=t[2],born=tonumber(t[3]),health=tonumber(t[4]),bond=tonumber(t[5]),education=tonumber(t[6]),parent=tonumber(t[7]),mode=t[8],attrs={}}
        if not int(c.born,-2920,s.day) or not int(c.health,0,100) or not int(c.bond,0,100) or not int(c.education,0,100) or not int(c.parent,1,#s.people) or (c.mode~='birth' and c.mode~='adopt') then return nil end
        for j,a in ipairs(C.attributes) do local v=tonumber(t[8+j]); if not int(v,1,10) then return nil end; c.attrs[a.id]=v end
        c.generation=#t==15 and tonumber(t[14]) or 1; c.promoted=#t==15 and tonumber(t[15]) or 0
        if not int(c.generation,1,1001) or not int(c.promoted,0,1) then return nil end
        f.children[i]=c
    end
    return f,pos
end
return F
