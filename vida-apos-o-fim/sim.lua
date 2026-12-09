local M = {}
local clamp = function(v,a,b) return math.max(a,math.min(b,v)) end
local function log(s,t)
    table.insert(s.log,1,t)
    while #s.log > 12 do table.remove(s.log) end
end
local function stat(s,k,n) s[k]=clamp(s[k]+n,0,100) end
local function roll(n) return math.random(100)<=n end
M.origins = {
    {name='Mecânico', skill=3, food=4, water=5, medicine=1, materials=3},
    {name='Enfermeiro', skill=1, food=4, water=5, medicine=4, materials=1},
    {name='Estudante', skill=2, food=5, water=6, medicine=1, materials=1},
}
function M.new(origin)
    local o=M.origins[origin or 1]
    return {origin=o.name, day=1,hour=8,age=28,health=100, hunger=85, thirst=85, energy=100, morale=75, food=o.food,water=o.water,medicine=o.medicine,materials=o.materials,skill=o.skill, shelter=1, trust=0,companion=0, infected=0,dead=0, pending=0, log={'Você encontrou um abrigo improvisado. O mundo não é mais o mesmo.'}}
end
local function advance(s,h)
    stat(s,'hunger',-h*1.5); stat(s,'thirst',-h*2); stat(s,'energy',-h*2)
    s.hour=s.hour+h
    while s.hour>=24 do
        s.hour=s.hour-24; s.day=s.day+1
        if (s.day-1)%365==0 then s.age=s.age+1 end
        if s.companion==1 then
            if s.food>0 and s.water>0 then
                s.food=s.food-1; s.water=s.water-1; s.trust=clamp(s.trust+3,0,100)
                if roll(30) then s.materials=s.materials+1; log(s,'Lia encontrou materiais perto do abrigo.') end
            else
                s.trust=clamp(s.trust-15,0,100); log(s,'Lia está ficando sem suprimentos.')
                if s.trust==0 then s.companion=0; log(s,'Lia decidiu deixar o abrigo.') end
            end
        end
        if roll(25) then stat(s,'morale',-5); log(s,'Gritos distantes interromperam o silêncio da noite.') end
    end
    if s.hunger==0 then stat(s,'health',-h*2) end
    if s.thirst==0 then stat(s,'health',-h*3) end
    if s.infected==1 then stat(s,'health',-h*2); log(s,'A infecção está se agravando.') end
    if s.health<=0 then s.dead=1; s.pending=0; log(s,'Sua história terminou.') end
end
M.actions={
    {'market','Mercado','Buscar comida e água'}, {'pharmacy','Farmácia','Buscar medicamentos'},
    {'house','Casas','Buscar materiais e suprimentos'}, {'eat','Comer','Consumir 1 alimento'},
    {'drink','Beber','Consumir 1 água'}, {'sleep','Dormir','Recuperar energia (8h)'},
    {'heal','Tratar ferimentos','Consumir 1 medicamento'}, {'build','Reforçar abrigo','Consumir 3 materiais'},
    {'talk','Conversar','Interagir com Lia'}, {'train','Treinar','Melhorar sobrevivência'},
}
local function explore(s,kind)
    if s.energy<12 then return false,'Você precisa descansar.' end
    local danger=clamp(38-s.skill*3-s.shelter,12,40)
    if roll(danger) then
        local dmg=math.random(8,24); stat(s,'health',-dmg); stat(s,'morale',-8)
        log(s,'Você escapou de infectados, mas perdeu '..dmg..' de saúde.')
        if roll(8) and s.infected==0 then s.infected=1; log(s,'Uma mordida deixou você infectado.') end
    end
    if kind=='market' then
        local f,w=math.random(0,3),math.random(0,3); s.food=s.food+f; s.water=s.water+w
        log(s,'Mercado: +'..f..' alimento, +'..w..' água.')
    elseif kind=='pharmacy' then
        local m=math.random(0,2); s.medicine=s.medicine+m; log(s,'Farmácia: +'..m..' medicamento.')
    else
        local m=math.random(1,3); s.materials=s.materials+m; s.food=s.food+1; log(s,'Casas: +'..m..' materiais, +1 alimento.')
    end
    if s.companion==0 and roll(35) then s.pending=1 end
    advance(s,4); return true
end
function M.act(s,id)
    if s.dead==1 then return false,'A partida terminou.' end
    if s.pending~=0 then return false,'Resolva o encontro primeiro.' end
    if id=='market' or id=='pharmacy' or id=='house' then return explore(s,id) end
    local h=1
    if id=='eat' then
        if s.food<1 then return false,'Sem alimento.' end
        s.food=s.food-1; stat(s,'hunger',35); log(s,'Você se alimentou.')
    elseif id=='drink' then
        if s.water<1 then return false,'Sem água.' end
        s.water=s.water-1; stat(s,'thirst',45); log(s,'Você bebeu água.')
    elseif id=='sleep' then
        h=8; stat(s,'morale',3); log(s,'Você descansou no abrigo.')
    elseif id=='heal' then
        if s.medicine<1 then return false,'Sem medicamentos.' end
        s.medicine=s.medicine-1; stat(s,'health',30); log(s,'Você tratou os ferimentos. Isso não cura a infecção.')
    elseif id=='build' then
        if s.materials<3 then return false,'Materiais insuficientes.' end
        if s.shelter>=5 then return false,'Abrigo no nível máximo.' end
        s.materials=s.materials-3; s.shelter=s.shelter+1; h=4; log(s,'Você reforçou o abrigo.')
    elseif id=='talk' then
        if s.companion==0 then return false,'Você ainda está sozinho.' end
        s.trust=clamp(s.trust+8,0,100); stat(s,'morale',8); h=2; log(s,'Você conversou com Lia sobre a vida antes do fim.')
    elseif id=='train' then
        if s.skill>=10 then return false,'Habilidade no nível máximo.' end
        if s.energy<15 then return false,'Você precisa descansar.' end
        s.skill=s.skill+1; h=4; log(s,'Você treinou técnicas de sobrevivência.')
    else return false,'Ação desconhecida.' end
    advance(s,h)
    if id=='sleep' and s.dead==0 then stat(s,'energy',70) end
    return true
end
function M.choose(s,id)
    if s.dead==1 or s.pending~=1 then return false,'Nenhum encontro ativo.' end
    if id=='invite' then s.companion=1; s.trust=45; stat(s,'morale',10); log(s,'Lia aceitou morar no abrigo. Ela consome 1 alimento e 1 água por dia.')
    elseif id=='share' then
        if s.food<1 then return false,'Sem alimento para compartilhar.' end
        s.food=s.food-1; stat(s,'morale',5); log(s,'Você compartilhou alimento com Lia. Ela seguiu viagem.')
    elseif id=='leave' then log(s,'Você se afastou sem interagir.')
    else return false,'Escolha inválida.' end
    s.pending=0; advance(s,1); return true
end
local keys={'day','hour','age','health','hunger','thirst','energy','morale','food','water','medicine','materials','skill','shelter','trust','companion','infected','dead','pending'}
function M.encode(s)
    local out={'V1',s.origin}
    for _,k in ipairs(keys) do out[#out+1]=tostring(s[k]) end
    for _,v in ipairs(s.log) do out[#out+1]=v end
    return table.concat(out,'\n')
end
function M.decode(str)
    if type(str)~='string' then return nil end
    local lines={}; for v in str:gmatch('[^\n]+') do lines[#lines+1]=v end
    if lines[1]~='V1' then return nil end
    local s={origin=lines[2],log={}}
    local valid=false; for _,o in ipairs(M.origins) do if s.origin==o.name then valid=true end end
    if not valid then return nil end
    for i,k in ipairs(keys) do local n=tonumber(lines[i+2]); if not n or n~=n or n<0 or n==math.huge then return nil end; s[k]=n end
    for i=#keys+3,math.min(#lines,#keys+14) do s.log[#s.log+1]=lines[i] end
    return s
end
return M
