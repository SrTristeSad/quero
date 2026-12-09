local T={}
T.stages={
    {name='Oficina',cost=5,points=0,shelter=2},
    {name='Gerador',cost=8,points=3,shelter=3},
    {name='Estação de água',cost=6,points=4,shelter=3},
    {name='Energia solar',cost=12,points=6,shelter=4},
    {name='Enfermaria elétrica',cost=8,points=8,shelter=5}
}
function T.new() return {level=0,research=0,fuel=0,energy=0,mode=1,outages=0,powered=0,crafted=0} end
function T.next(s) return T.stages[s.tech.level+1] end
function T.loot(s,kind,log,random)
    random=random or math.random
    if kind~='house' and kind~='market' then return end
    if random(100)<=25 and s.tech.fuel<100 then
        s.tech.fuel=math.min(100,s.tech.fuel+2)
        log(s,'Combustível recuperado: até 2 unidades.')
    end
end
function T.action(s,id,log)
    local t=s.tech
    if id=='research' then
        if t.level<1 or t.level>=#T.stages then return false,'Pesquisa indisponível.' end
        local need=T.next(s).points
        if t.research>=need then return false,'Pesquisa concluída; instale a tecnologia.' end
        t.research=math.min(need,t.research+(s.character.attrs.intellect>=7 and 2 or 1))
        log(s,'Pesquisa: '..t.research..'/'..need..'.')
    elseif id=='build' then
        local d=T.next(s)
        if not d then return false,'Todas as tecnologias instaladas.' end
        if s.shelter<d.shelter or t.research<d.points or s.materials<d.cost then return false,'Requisitos de instalação não atingidos.' end
        s.materials=s.materials-d.cost; t.level=t.level+1; t.research=0
        log(s,'Tecnologia recuperada: '..d.name..'.')
    elseif id=='toggle' then
        if t.level<2 then return false,'Instale o gerador primeiro.' end
        t.mode=1-t.mode
        log(s,t.mode==1 and 'Rede elétrica ativada.' or 'Rede elétrica desativada.')
    elseif id=='coat' then
        if t.level<1 or s.materials<3 then return false,'Requer oficina e 3 materiais.' end
        if s.gear.condition[4]>=80 then return false,'O casaco já está em boas condições.' end
        s.materials=s.materials-3; s.gear.condition[4]=80; t.crafted=t.crafted+1
        log(s,'Casaco reforçado confeccionado.')
    elseif id=='vest' then
        if t.level<2 or t.energy<2 or s.materials<5 then return false,'Requer gerador instalado, 2 energia e 5 materiais.' end
        if s.gear.condition[5]>=80 then return false,'O colete já está em boas condições.' end
        s.materials=s.materials-5; t.energy=t.energy-2; s.gear.condition[5]=80; t.crafted=t.crafted+1
        log(s,'Colete de proteção recuperado na oficina.')
    else return false,'Ação desconhecida.' end
    return true
end
function T.daily(s,log)
    local t=s.tech
    if t.level<2 or t.mode==0 then return end
    local generation=0
    if t.level>=4 then
        local w=require('climate').weather(s.day,12)
        generation=w.rain==2 and 1 or w.rain==1 and 2 or 4
    end
    if generation<4 and t.fuel>0 and t.energy<20 then t.fuel=t.fuel-1; generation=generation+4 end
    if generation==0 then
        if t.energy==0 then t.outages=t.outages+1; log(s,'Rede elétrica sem energia.') end
    else
        t.powered=t.powered+1
        t.energy=math.min(20,t.energy+generation)
    end
    if t.level>=3 and t.energy>=2 then
        t.energy=t.energy-2; s.water=s.water+3
        log(s,'Estação de água: +3 águas.')
    end
    if t.level>=5 and t.energy>=2 then
        t.energy=t.energy-2
        local treated=0
        for _,n in ipairs(s.people) do
            if n.status=='camp' and n.health>0 and n.health<100 then
                n.health=math.min(100,n.health+3); treated=treated+1
            end
        end
        if treated>0 then log(s,'A enfermaria prestou cuidados a '..treated..' moradores.') end
    end
end
function T.encode(t)
    return table.concat({t.level,t.research,t.fuel,t.energy,t.mode,t.outages,t.powered,t.crafted},'|')
end
function T.decode(line,s)
    local a={}
    for v in (line or ''):gmatch('[^|]+') do
        local n=tonumber(v); if not n or n<0 or n>1000000000 or n%1~=0 then return nil end
        a[#a+1]=n
    end
    if #a~=8 or a[1]>#T.stages or a[3]>100 or a[4]>20 or a[5]>1 then return nil end
    if a[1]>0 and s.shelter<T.stages[a[1]].shelter then return nil end
    local nextStage=T.stages[a[1]+1]
    if a[2]>(nextStage and nextStage.points or 0) or (a[1]<2 and a[4]>0) then return nil end
    return {level=a[1],research=a[2],fuel=a[3],energy=a[4],mode=a[5],outages=a[6],powered=a[7],crafted=a[8]}
end
return T
