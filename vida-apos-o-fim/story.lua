local E={}
local P=require('people')
local function clamp(v) return math.max(0,math.min(100,v)) end
local function int(v,a,b) return type(v)=='number' and v>=a and v<=b and v%1==0 end
E.defs={
    {title='Um pedido de ajuda',body='Uma viajante pede suprimentos para continuar a viagem. Ela promete lembrar da sua ajuda.',choices={{'Compartilhar','2 alimentos e 2 águas'},{'Recusar','Preservar seus recursos'}}},
    {title='Vazamento no estoque',body='Uma parte da reserva de água está ameaçada por um recipiente danificado.',choices={{'Reparar','2 materiais'},{'Aceitar a perda','Até 4 águas'}}},
    {title='Discussão no abrigo',body='Um morador está insatisfeito com a divisão de tarefas e pede uma conversa.',choices={{'Ouvir e mediar','Melhora a confiança'},{'Ignorar','Reduz a confiança'}}},
    {title='Um sinal de esperança',body='Você encontra uma mensagem antiga indicando suprimentos esquecidos. A busca pode ser cansativa.',choices={{'Investigar','Requer energia 25; resultado depende da habilidade'},{'Não arriscar','Sem custo'}}},
    {title='Febre no abrigo',body='Um morador está doente e precisa de cuidados. Os medicamentos são escassos.',choices={{'Oferecer medicamento','1 medicamento'},{'Repouso sem medicamento','Reduz a saúde do morador'}}},
    {title='Uma gentileza lembrada',body='A viajante retornou com suprimentos em agradecimento.',choices={{'Retorno da viajante','+3 alimentos e +3 águas'}}}
}
function E.new(day)
    return {nextDay=day+5,active=0,target=0,due=0,history={}}
end
function E.pending(s) return s.story and s.story.active~=0 end
local function record(s,id,choice,target)
    local h=s.story.history
    h[#h+1]={day=s.day,id=id,choice=choice,target=target or 0}
    if #h>24 then table.remove(h,1) end
end
function E.daily(s,log)
    local q=s.story
    if s.dead==1 or s.health<=0 then return end
    if q.due>0 and s.day>=q.due then
        q.due=0; s.food=s.food+3; s.water=s.water+3
        record(s,6,1,0); log(s,'A viajante voltou: +3 alimentos e +3 águas.')
    end
    if q.active~=0 or s.pending~=0 or s.day<q.nextDay then return end
    local residents={}
    for _,n in ipairs(s.people) do
        if n.status=='camp' and n.health>0 then residents[#residents+1]=n end
    end
    local candidates={1,2,4}
    if #residents>0 then candidates[#candidates+1]=3; candidates[#candidates+1]=5 end
    if q.due>0 then table.remove(candidates,1) end
    local id=candidates[(s.day-1)%#candidates+1]
    q.active=id; q.target=0
    if id==3 or id==5 then q.target=residents[(s.day-1)%#residents+1].id end
    log(s,'Acontecimento: '..E.defs[id].title..'.')
end
function E.resolve(s,choice,log)
    local q=s.story; local id=q.active
    if not int(choice,1,2) or id<1 or id>5 then return false,'Escolha indisponível.' end
    local n=P.get(s,q.target)
    if id==1 then
        if choice==1 then
            if s.food<2 or s.water<2 then return false,'Suprimentos insuficientes.' end
            s.food=s.food-2; s.water=s.water-2; s.morale=clamp(s.morale+8)
            q.due=s.day+5; log(s,'Você ajudou a viajante. Ela seguiu viagem.')
        else s.morale=clamp(s.morale-3); log(s,'Você preservou os suprimentos.') end
    elseif id==2 then
        if choice==1 then
            if s.materials<2 then return false,'Materiais insuficientes.' end
            s.materials=s.materials-2; log(s,'Você reparou o recipiente.')
        else s.water=math.max(0,s.water-4); log(s,'Parte da reserva de água foi perdida.') end
    elseif id==3 then
        if n and n.status=='camp' then
            n.trust=clamp(n.trust+(choice==1 and 12 or -10)); P.sync(s)
            log(s,choice==1 and 'A conversa resolveu a discussão.' or 'A discussão ficou sem solução.')
        else log(s,'O morador já não está disponível.') end
    elseif id==4 then
        if choice==1 then
            if s.energy<25 then return false,'Você precisa de energia 25.' end
            if s.skill>=4 then s.materials=s.materials+4; s.food=s.food+2; log(s,'A busca encontrou suprimentos.')
            else s.materials=s.materials+1; s.energy=clamp(s.energy-15); log(s,'A busca foi cansativa e rendeu pouco.') end
        else log(s,'Você decidiu não investigar.') end
    elseif id==5 then
        if n and n.status=='camp' and n.health>0 then
            if choice==1 then
                if s.medicine<1 then return false,'Sem medicamentos.' end
                s.medicine=s.medicine-1; n.health=clamp(n.health+20); n.trust=clamp(n.trust+8); P.sync(s)
                log(s,'Você prestou cuidados ao morador.')
            else n.health=math.max(1,n.health-15); log(s,'A doença exigirá mais cuidados.') end
        else log(s,'O morador já não está disponível.') end
    end
    record(s,id,choice,q.target)
    q.active=0; q.target=0; q.nextDay=s.day+5+(#q.history%3)
    return true
end
function E.clear(s)
    s.story.active=0; s.story.target=0; s.story.nextDay=s.day+5
end
function E.encode(s)
    local q=s.story
    local out={table.concat({q.nextDay,q.active,q.target,q.due,#q.history},'|')}
    for _,h in ipairs(q.history) do out[#out+1]=table.concat({h.day,h.id,h.choice,h.target},'|') end
    return out
end
local function split(line)
    local t={}
    for v in (line or ''):gmatch('[^|]+') do local n=tonumber(v); if not int(n,0,1000000000) then return {} end; t[#t+1]=n end
    return t
end
function E.decode(lines,pos,s)
    local t=split(lines[pos])
    if #t~=5 or not int(t[1],1,1000000000) or not int(t[2],0,5) or not int(t[3],0,#s.people) or not int(t[4],0,s.day+5) or not int(t[5],0,24) then return nil end
    local q={nextDay=t[1],active=t[2],target=t[3],due=t[4],history={}}
    if q.active>0 and (s.pending~=0 or s.dead==1 or q.nextDay>s.day) then return nil end
    if (q.active==3 or q.active==5)~=(q.target>0) then return nil end
    local last=0; local count=t[5]; pos=pos+1
    for i=1,count do
        t=split(lines[pos]); pos=pos+1
        if #t~=4 or not int(t[1],math.max(1,last),s.day) or not int(t[2],1,6) or not int(t[3],1,t[2]==6 and 1 or 2) or not int(t[4],0,#s.people) then return nil end
        if (t[2]==3 or t[2]==5)~=(t[4]>0) then return nil end
        q.history[i]={day=t[1],id=t[2],choice=t[3],target=t[4]}; last=t[1]
    end
    return q,pos
end
return E
