local sim=require('sim')
local ui=require('ui')
local art=require('art')
local sound=require('soundscape')
local store=require('save_store')
local utf8=require('utf8')
local draft,originIndex
local g=love.graphics
local W,H=720,900
local state,screen,notice='','menu',''
local buttons,fonts={},{}
local selected,page=1,1
local peopleFilter='living'
local childSelected,childPage=1,1
local historyPage=1
local tradeGive,tradeTake,tradeQty=1,3,1
local stopTrade=true
local stopTerritory=true
local regionSelected=1
local factionSelected=1
local campPage=1
local storyPage=1
local schoolPage=1
local activeTab=1
local hasSave=false
local saveWarning=''
local scale,ox,oy=1,0,0
local palette=ui.palette
local function col(c) g.setColor(c) end
local function rect(c,x,y,w,h,r) col(c); g.rectangle('fill',x,y,w,h,r or 0,r or 0) end
local function text(t,x,y,size,c,w,align)
    g.setFont(fonts[size or 16]); col(c or palette.text)
    if w then g.printf(t,x,y,w,align or 'left') else g.print(t,x,y) end
end
local function button(x,y,w,h,title,sub,fn)
    local mx,my=love.mouse.getPosition(); mx=(mx-ox)/scale; my=(my-oy)/scale
    local hover=mx>=x and mx<=x+w and my>=y and my<=y+h
    rect(hover and palette.hover or palette.panel,x,y,w,h,7)
    col(hover and palette.accent or palette.border); g.rectangle('line',x,y,w,h,7,7)
    text(title,x+12,y+(sub and 5 or math.max(4,math.floor((h-19)/2))),16,palette.text,w-24)
    if sub then text(sub,x+12,y+25,12,palette.muted,w-24) end
    buttons[#buttons+1]={x=x,y=y,w=w,h=h,fn=fn}
end
local function playerKey(s)
    if s.legacy.current>0 then return 'kin:'..s.legacy.current..':'..s.character.name end
    return 'player:'..s.character.name
end
local function npcKey(n) return 'npc:'..n.id..':'..n.name end
local function save()
    if type(state)=='table' then
        local ok,msg=store.save(love.filesystem,sim,state)
        saveWarning=ok and '' or (msg or 'Falha no salvamento.')
        return ok,msg
    end
end
local function start(i)
    local nextState=sim.new(i,draft)
    if not nextState then notice='Nome ou atributos inválidos.'; return end
    state=nextState; activeTab=1; selected=1; page=1; screen='game'; notice=''; save()
end
local function action(id,choice)
    local ok,msg
    if choice then ok,msg=sim.choose(state,id) else ok,msg=sim.act(state,id) end
    notice=msg or ''; if ok then save() end
end
function love.load()
    love.graphics.setDefaultFilter('linear','linear')
    math.randomseed(os.time())
    sound.init(love)
    local settings=love.filesystem.read('audio.txt')
    sound.set(tonumber(settings) or 1)
    for _,s in ipairs({12,14,16,18,22,30,38}) do fonts[s]=g.newFont(s) end
end
local function bar(label,value,x,y,color)
    text(label,x,y,14,palette.muted); text(tostring(math.floor(value))..'%',x,y,14,palette.text,208,'right')
    rect({.23,.26,.27},x,y+22,208,7,3); rect(color,x,y+22,208*value/100,7,3)
end
local function menu()
    rect(palette.panel,22,22,676,250,12)
    art.scene(g,'city',443,48,235,175,18,0)
    rect(palette.accent,40,50,64,4,2)
    text('VIDA APÓS O FIM',40,70,38,palette.accent,395)
    text('O mundo acabou. Sua vida ainda não.',40,132,22,palette.text,380)
    text('Sobreviva, construa vínculos e deixe um legado.',40,182,16,palette.muted,380)
    text('SIMULADOR DE VIDA • RPG PÓS-APOCALÍPTICO',40,230,12,palette.muted,640)
    hasSave=store.exists(love.filesystem)
    if hasSave then
        button(22,292,676,62,'Continuar partida','Retomar sua história',function()
            local s,source=store.load(love.filesystem,sim)
            if s then
                state=s; activeTab=1; screen='game'; saveWarning=''
                notice=source~='main' and 'Partida recuperada de uma cópia de segurança.' or ''
            else notice=source end
        end)
    end
    text('NOVA HISTÓRIA',22,386,18,palette.accent)
    if hasSave then text('Uma nova partida substituirá o salvamento atual após confirmação.',22,415,14,palette.muted,676) end
    local subs={'Materiais e experiência técnica','Medicamentos para os primeiros dias','Mais alimentos e água'}
    for i,o in ipairs(sim.origins) do
        local index=i
        button(22,452+(i-1)*72,676,62,o.name,subs[i],function()
            originIndex=index; draft=sim.character.draft(sim.origins[index].name); draft.name=''
            screen=hasSave and 'newconfirm' or 'create'; notice=''
        end)
    end
    button(22,690,676,48,'Áudio: '..sound.labels[sound.mode+1],nil,function()
        sound.set((sound.mode+1)%3); love.filesystem.write('audio.txt',tostring(sound.mode))
    end)
    text(saveWarning~='' and saveWarning or notice,22,760,16,palette.danger,676)
    text('VERSÃO 0.30  •  LÖVE 2D',22,850,12,palette.muted,676,'center')
end
local function newconfirmScreen()
    text('NOVA HISTÓRIA',22,100,30,palette.accent,676,'center')
    text('Iniciar outra vida substituirá seu salvamento atual somente quando o novo personagem for criado.',36,180,18,palette.text,648,'center')
    button(36,320,648,60,'Criar novo personagem',nil,function() screen='create'; notice='' end)
    button(36,400,648,60,'Cancelar',nil,function() screen='menu'; notice='' end)
end
local function navigate(id)
    if id=='politics' and state.settlement.founded==0 then notice='Funde seu assentamento para acessar o governo.'; return end
    if id=='people' then page=1; peopleFilter='living' elseif id=='family' then childPage=1 elseif id=='storylog' then storyPage=1 elseif id=='settlement' then campPage=1 elseif id=='school' then schoolPage=1 end
    screen=id; notice=''
end
local function game()
    local s=state
    text('VIDA APÓS O FIM',22,14,22,palette.accent)
    local w=sim.climate.weather(s.day,s.hour)
    text(string.format('DIA %d  /  %02d:00',s.day,s.hour),380,18,18,palette.text,318,'right')
    art.portrait(g,playerKey(s),22,40,33,s.age,s.dead==1)
    text(s.character.name..'  •  '..s.age..' anos  •  Nível '..s.character.level,64,46,14,palette.muted,375)
    text(w.season..' • '..w.temperature..' °C',460,46,14,palette.muted,238,'right')
    rect(palette.panel,22,77,676,132,8)
    bar('Saúde',s.health,34,90,{.80,.38,.35}); bar('Saciedade',s.hunger,256,90,{.82,.66,.36}); bar('Hidratação',s.thirst,478,90,{.35,.63,.83})
    bar('Energia',s.energy,34,143,{.55,.75,.44}); bar('Moral',s.morale,256,143,{.65,.52,.76})
    text('Sobrevivência',478,143,14,palette.muted); text('Nível '..s.skill..' / 10',478,165,16,palette.accent)
    if s.infected==1 then text('INFECTADO',478,185,12,palette.danger)
    else text(string.format('Corpo: %.1f °C',s.climate.body/10),478,185,12,palette.muted) end
    local resources={{'Alimento',s.food},{'Água',s.water},{'Remédio',s.medicine},{'Materiais',s.materials}}
    for i,v in ipairs(resources) do local x=22+(i-1)*171; rect(palette.panel,x,221,163,58,6); text(v[1],x+10,229,12,palette.muted); text(tostring(v[2]),x+10,245,22,palette.text) end
    local alert,color=ui.alert(s)
    text(alert,22,290,14,palette[color],350)
    text('Abrigo '..s.shelter..' • Vagas '..sim.family.occupied(s)..'/'..sim.people.capacity(s),382,290,14,palette.muted,316,'right')
    if s.dead==1 then
        rect(palette.panel,22,326,676,300,8); text('FIM DE UMA VIDA',38,363,30,palette.danger,644,'center')
        text('Você sobreviveu até o dia '..s.day..'.',38,420,18,palette.text,644,'center')
        local heirs=sim.legacy.candidates(s)
        if #heirs>0 then
            button(120,475,480,58,'Continuar como descendente',#heirs..' sucessor(es) disponível(is)',function() screen='family'; childSelected=heirs[1].id; childPage=math.ceil(childSelected/5); notice='' end)
        else text('Nenhum filho adulto e vivo disponível.',38,475,16,palette.muted,644,'center') end
        button(120,550,480,50,'Voltar ao início',nil,function() screen='menu'; notice='' end)
    elseif sim.story.pending(s) then
        local e=sim.story.defs[s.story.active]
        rect(palette.panel,22,326,676,300,8)
        text(e.title,36,340,22,palette.accent,648)
        local n=sim.people.get(s,s.story.target)
        text(e.body..(n and ('\nMorador: '..n.name) or ''),36,380,16,palette.text,648)
        for i,c in ipairs(e.choices) do
            local choice=i
            button(36,470+(i-1)*65,648,55,c[1],c[2],function()
                local ok,msg=sim.storyAction(s,choice); notice=msg or ''; if ok then save() end
            end)
        end
    elseif s.pending==1 then
        rect(palette.panel,22,326,676,300,8); text('ENCONTRO INESPERADO',36,340,22,palette.accent)
        local n=sim.people.get(s,s.encounter)
        art.portrait(g,npcKey(n),608,345,76,n.age,false)
        text(n.name..', '..n.age..' anos • '..n.job..' • '..n.trait..'\nConfiança: '..n.trust..'%. Você encontra essa pessoa durante a exploração.',36,378,16,palette.text,555)
        button(36,438,648,50,'Convidar para o abrigo','Consumo diário de alimento e água',function() action('invite',true) end)
        button(36,495,648,50,'Compartilhar alimento','Consome 1 alimento',function() action('share',true) end)
        button(36,552,648,50,'Seguir sozinho',nil,function() action('leave',true) end)
    else
        for i,tab in ipairs(ui.tabs) do
            local id=i; local x=22+(i-1)*171
            button(x,319,163,36,tab.name,nil,function() activeTab=id; notice='' end)
            if activeTab==i then rect(palette.accent,x+8,350,147,3,1) end
        end
        for i,a in ipairs(ui.cards(activeTab,sim.actions,s)) do
            local id,kind=a.id,a.kind
            local x,y,w,h=ui.layout(i)
            button(x,y,w,h,a.title,a.sub,function()
                if kind=='action' then action(id,false) else navigate(id) end
            end)
        end
        if activeTab~=1 then
            local kind=activeTab==2 and 'people' or activeTab==3 and 'shelter' or 'city'
            art.scene(g,kind,22,525,676,92,s.hour,w.rain)
            text(ui.tabs[activeTab].subtitle,34,592,14,palette.text,650)
        end
    end
    text(saveWarning~='' and saveWarning or notice,22,632,14,palette.danger,676)
    rect(palette.panel,22,659,676,178,8); text('DIÁRIO DE SOBREVIVÊNCIA',34,670,14,palette.accent)
    local y=695
    for i=1,math.min(#s.log,5) do
        local _,lines=fonts[14]:getWrap(s.log[i],650); local h=#lines*17
        if y+h>830 then break end
        text(s.log[i],34,y,14,i==1 and palette.text or palette.muted,650); y=y+h+5
    end
    button(22,850,145,39,'Menu',nil,function() save(); screen='menu'; notice='' end)
    if s.dead==1 then
        button(180,850,250,39,'Família e legado',nil,function() navigate('family') end)
    elseif s.pending==0 and not sim.story.pending(s) then
        button(180,850,250,39,'Avançar tempo',nil,function() navigate('routine') end)
        button(443,850,255,39,'Saúde e clima',nil,function() navigate('health') end)
    end
end
local function peopleScreen()
    local s=state
    text('SOBREVIVENTES',22,20,30,palette.accent)
    local P=sim.people
    text('Moradores: '..P.count(s)..'/'..P.capacity(s)..' • Vivos: '..P.living(s.people),22,65,16,palette.muted,450)
    button(480,54,218,39,peopleFilter=='living' and 'Ver falecidos' or 'Ver vivos',nil,function()
        peopleFilter=peopleFilter=='living' and 'dead' or 'living'; page=1; selected=0; notice=''
    end)
    local roster=P.list(s.people,peopleFilter)
    local count=#roster
    local maxpage=math.max(1,math.ceil(count/6)); page=math.min(page,maxpage)
    for i=(page-1)*6+1,math.min(page*6,count) do
        local n=roster[i]; local id=n.id
        local status=({camp='Abrigo',away='Fora do abrigo',dead='Falecido'})[n.status]
        local y=105+((i-1)%6)*58
        button(22,y,676,53,n.name..' • '..n.age..' anos',(n.age<18 and 'Menor de idade' or n.job)..' / '..status..' / Confiança '..n.trust..'%',function() selected=id; notice='' end)
        art.portrait(g,npcKey(n),648,y+4,45,n.age,n.status=='dead')
    end
    button(22,460,160,36,'Anterior',nil,function() page=math.max(1,page-1) end)
    button(538,460,160,36,'Próxima',nil,function() page=math.min(maxpage,page+1) end)
    text(page..' / '..maxpage,200,469,14,palette.muted,320,'center')
    local n=sim.people.get(s,selected)
    if not n or (peopleFilter=='dead')~=(n.status=='dead') then
        n=roster[(page-1)*6+1]; selected=n and n.id or 0
    end
    if n then
        rect(palette.panel,22,511,676,278,8)
        text(n.name..' • '..(n.age<18 and 'Em crescimento' or n.job),36,524,22,palette.accent)
        text('Personalidade: '..n.trait..'  /  Saúde: '..n.health..'%  /  Habilidade: '..n.skill,36,558,14,palette.text,648)
        local partnerId,pair=sim.households.partner(s,n.id)
        local parents=s.households.parents[n.id]
        local relation=n.age<18 and 'Em crescimento' or sim.people.relation(n)
        if partnerId then relation='União com '..P.get(s,partnerId).name..(pair.due>0 and (' • Nascimento em '..math.max(0,pair.due-s.day)..' dias') or '') end
        if parents then relation=relation..' • Pais: '..P.get(s,parents.a).name..' e '..P.get(s,parents.b).name end
        text(relation,36,582,14,palette.muted,648)
        local education=s.school.students[n.id]
        if education and n.age<18 then text('Educação: '..education.education..'%',36,600,12,palette.accent,648) end
        local worker=sim.economy.get(s,n.id)
        if worker then
            local role=sim.settlement.effectiveRole(s,n.id)
            text(sim.economy.roles[role]..' • Nível '..sim.economy.rank(worker,role)..' • '..worker.credits..' créditos • '..worker.days..' dias de trabalho',36,600,12,palette.accent,648)
        end
        if n.status=='camp' and s.dead==0 and s.pending==0 then
            local function interact(a) local ok,msg=sim.interact(s,n.id,a); notice=msg or ''; if ok then save() end end
            button(36,620,314,55,'Conversar','2 horas',function() interact('talk') end)
            button(368,620,316,55,'Cuidar','1 medicamento',function() interact('help') end)
            if n.age<18 then
                text('Este morador ainda está crescendo.',36,690,16,palette.muted,648)
            elseif partnerId then
                text('Este morador tem sua própria união.',36,690,16,palette.muted,648)
            elseif n.kin==1 then
                text('Este sobrevivente faz parte da família.',36,690,16,palette.muted,648)
            elseif n.bond~=1 then
                button(36,680,648,52,'Construir amizade','Requer 65% de confiança',function() interact('friend') end)
            else
                button(36,680,314,52,'Tempo juntos','Aumenta afinidade',function() interact('affection') end)
                if n.romance==1 then
                    button(368,680,316,52,'Pedir casamento','7 dias de namoro / afinidade 80',function() interact('marry') end)
                elseif n.romance~=2 then
                    button(368,680,316,52,'Pedir namoro','Confiança 75 / afinidade 50',function() interact('date') end)
                end
                if n.romance==1 or n.romance==2 then
                    button(36,738,648,48,'Encerrar relacionamento',nil,function() screen='breakup'; notice='' end)
                end
            end
        end
    else text(peopleFilter=='dead' and 'Nenhum falecido registrado.' or 'Explore para encontrar outros sobreviventes.',22,540,16,palette.muted,676,'center') end
    text(saveWarning~='' and saveWarning or notice,22,803,14,palette.danger,676)
    button(22,850,180,39,'Voltar',nil,function() screen='game'; notice='' end)
end
local function createScreen()
    text('CRIAÇÃO DE PERSONAGEM',22,20,30,palette.accent)
    text('Profissão: '..sim.origins[originIndex].name,22,65,18,palette.muted)
    text('Nome (digite abaixo)',22,106,14,palette.muted)
    rect(palette.panel,22,130,676,55,7)
    text(draft.name..'_',36,146,22,palette.text,648)
    button(22,200,328,48,'Idade: '..draft.age..' anos',nil,function() draft.age=draft.age>=65 and 18 or draft.age+1 end)
    button(370,200,328,48,sim.character.identities[draft.identity],nil,function() draft.identity=draft.identity%#sim.character.identities+1 end)
    button(22,254,160,35,'- idade',nil,function() draft.age=math.max(18,draft.age-1) end)
    text('Pontos disponíveis: '..draft.points,22,308,18,palette.accent)
    for i,a in ipairs(sim.character.attributes) do
        local y=345+(i-1)*76; local id=a.id
        local bonus=sim.character.roles[sim.origins[originIndex].name][id] or 0
        text(a.label..'  '..draft.attrs[id]..' (+'..bonus..' profissão)',22,y,18,palette.text)
        text(a.description,22,y+25,14,palette.muted,490)
        button(510,y,80,46,'-',nil,function() sim.character.allocate(draft,id,-1) end)
        button(608,y,90,46,'+',nil,function() sim.character.allocate(draft,id,1) end)
    end
    text(saveWarning~='' and saveWarning or notice,22,745,14,palette.danger,676)
    button(22,785,190,60,'Voltar',nil,function() screen='menu'; notice='' end)
    button(230,785,468,60,'Começar a sobreviver','Pontos não gastos serão descartados',function() start(originIndex) end)
end
local function profileScreen()
    local s=state; local q=s.character
    text('FICHA DO PERSONAGEM',22,20,30,palette.accent)
    art.portrait(g,playerKey(s),582,70,116,s.age,s.dead==1)
    text(q.name,22,72,30,palette.text,550)
    text(s.age..' anos • '..sim.character.identities[q.identity]..' • '..s.origin,22,118,16,palette.muted,550)
    text('Nível '..q.level..'   •   XP '..q.xp..' / '..q.level*40,22,170,22,palette.accent)
    rect(palette.panel,22,210,676,12,4); rect(palette.accent,22,210,676*q.xp/(q.level*40),12,4)
    text('Pontos de atributo: '..q.points,22,250,18,palette.text)
    for i,a in ipairs(sim.character.attributes) do
        local y=295+(i-1)*85; local id=a.id
        rect(palette.panel,22,y,676,73,7)
        text(a.label..'  '..q.attrs[id]..' / 10',36,y+10,18,palette.text)
        text(a.description,36,y+37,14,palette.muted,530)
        if q.points>0 and q.attrs[id]<10 and s.dead==0 and s.pending==0 then
            button(595,y+12,90,46,'+',nil,function() local ok,msg=sim.upgrade(s,id); notice=msg or ''; if ok then save() end end)
        end
    end
    text(saveWarning~='' and saveWarning or notice,22,765,14,palette.danger,676)
    button(22,850,180,39,'Voltar',nil,function() screen='game'; notice='' end)
end
function love.textinput(t)
    if screen=='create' and #draft.name+#t<=48 and not t:find('[%c|]') then draft.name=draft.name..t end
end
local function familyScreen()
    local s=state; local f=s.family; local F=sim.family
    text('FAMÍLIA',22,20,30,palette.accent)
    local partner=sim.people.activePartner(s)
    text(partner and (sim.people.relation(partner)..': '..partner.name) or 'Sem relacionamento ativo',22,65,18,palette.muted)
    text('Vagas ocupadas/reservadas: '..F.occupied(s)..' / '..sim.people.capacity(s),22,94,14,palette.muted)
    local function act(action,id)
        local ok,msg=sim.familyAction(s,action,id); notice=msg or ''; if ok then save() end
    end
    if f.pending then
        local p=f.pending
        text((p.mode=='birth' and 'Nascimento previsto' or 'Acolhimento previsto')..' em '..math.max(0,p.due-s.day)..' dias',22,135,18,palette.accent,676)
        if p.mode=='birth' then text('Condições da gestação: '..p.health..'% • +1 alimento e água/dia',22,163,14,palette.muted,676) end
    elseif s.dead==0 and s.pending==0 then
        button(22,125,332,55,'Planejar nascimento','Gestação abstrata: 280 dias',function() act('birth') end)
        button(366,125,332,55,'Planejar acolhimento','Chegada em 7 dias',function() act('adopt') end)
    end
    text('FAMILIARES ('..#f.children..')',22,205,18,palette.accent)
    button(430,196,268,35,'Legado • Geração '..sim.legacy.generation(s),nil,function() screen='history'; historyPage=1; notice='' end)
    local maxpage=math.max(1,math.ceil(#f.children/5)); childPage=math.min(childPage,maxpage)
    for i=(childPage-1)*5+1,math.min(childPage*5,#f.children) do
        local c=f.children[i]; local id=c.id
        local info=c.promoted==1 and F.relation(s,c) or (c.health>0 and (F.relation(s,c)..' / Saúde '..c.health..'% / Vínculo '..c.bond..'%') or 'Falecido')
        local label=c.promoted==1 and c.name or (c.name..' • '..F.age(s,c)..' anos')
        local y=240+((i-1)%5)*55
        button(22,y,676,50,label,info,function() childSelected=id; notice='' end)
        art.portrait(g,'kin:'..c.id..':'..c.name,651,y+4,42,F.age(s,c),c.health==0)
    end
    button(22,522,160,35,'Anterior',nil,function() childPage=math.max(1,childPage-1) end)
    button(538,522,160,35,'Próxima',nil,function() childPage=math.min(maxpage,childPage+1) end)
    text(childPage..' / '..maxpage,200,530,14,palette.muted,320,'center')
    local c=F.get(s,childSelected)
    if c then
        rect(palette.panel,22,570,676,224,8)
        text(c.name..' • '..(c.mode=='birth' and 'Nascimento' or 'Acolhimento'),36,580,22,palette.accent)
        text('Educação: '..c.education..'%  •  Vínculo: '..c.bond..'%',36,612,14,palette.text)
        local a=c.attrs
        text('FOR '..a.strength..'  AGI '..a.agility..'  INT '..a.intellect..'  CAR '..a.charisma..'  RES '..a.endurance,36,636,14,palette.muted,648)
        if sim.legacy.eligible(s,c) then
            button(36,670,648,56,'Assumir esta vida','Continua no mesmo mundo',function() screen='inherit'; notice='' end)
        elseif c.health>0 and c.promoted~=1 and s.dead==0 and s.pending==0 then
            button(36,670,209,56,'Tempo juntos','2 horas',function() act('bond',c.id) end)
            button(255,670,209,56,'Cuidar','1 medicamento',function() act('heal',c.id) end)
            button(474,670,210,56,'Ensinar','A partir de 5 anos',function() act('teach',c.id) end)
        end
    else text('Ainda não há filhos registrados.',22,590,16,palette.muted,676,'center') end
    text(saveWarning~='' and saveWarning or notice,22,803,14,palette.danger,676)
    button(22,850,180,39,'Voltar',nil,function() screen='game'; notice='' end)
end
local function farmScreen()
    local s=state; local f=s.farm; local F=sim.farm
    local season,rain=F.season(s.day)
    text('PRODUÇÃO DO ABRIGO',22,22,30,palette.accent)
    button(475,20,223,42,'Criação de animais',nil,function() screen='animals'; notice='' end)
    button(460,68,238,36,'Tecnologia',nil,function() screen='tech'; notice='' end)
    text(season..' • Abrigo nível '..s.shelter..' • Dia '..s.day,22,76,18,palette.muted)
    text('Alimento: '..s.food..'   Água: '..s.water..'   Materiais: '..s.materials,22,114,18,palette.text)
    local function build(id)
        local ok,msg=sim.farmAction(s,id); notice=msg or ''; if ok then save() end
        if s.dead==1 then screen='game' end
    end
    rect(palette.panel,22,170,676,216,8)
    text('HORTA • Nível '..f.garden,36,185,22,palette.accent)
    text('Colheita: '..8*f.garden..' alimentos a cada 4 dias irrigados.',36,225,16,palette.text,648)
    text('Irrigação: '..f.garden..' águas/dia  •  Crescimento: '..f.growth..'/4',36,255,14,palette.muted)
    text('Colheitas concluídas: '..f.harvests,36,282,14,palette.muted)
    local gm,gf,gw=F.cost(s,'garden')
    if f.garden<s.shelter and f.garden<5 then
        button(36,316,648,55,'Construir / ampliar horta',gm..' materiais + '..gf..' alimentos + '..gw..' água | 4h',function() build('garden') end)
    else text('Limite atual do abrigo atingido.',36,335,14,palette.muted) end
    rect(palette.panel,22,405,676,185,8)
    text('CAPTAÇÃO • Nível '..f.collector,36,420,22,palette.accent)
    text('Produção nesta estação: '..rain*f.collector..' águas/dia.',36,461,16,palette.text)
    local cm=F.cost(s,'collector')
    if f.collector<s.shelter and f.collector<5 then
        button(36,519,648,55,'Construir / ampliar captação',cm..' materiais | 4h',function() build('collector') end)
    else text('Limite atual do abrigo atingido.',36,540,14,palette.muted) end
    text('A captação e a irrigação acontecem antes do consumo diário dos moradores. A horta pausa se faltar água. A produção continua no avanço automático do tempo.',22,625,16,palette.muted,676)
    text(saveWarning~='' and saveWarning or notice,22,735,16,palette.danger,676)
    button(22,850,180,39,'Voltar',nil,function() screen='game'; notice='' end)
end
local function techScreen()
    local s=state; local T=sim.tech; local t=s.tech
    text('RECONSTRUÇÃO TECNOLÓGICA',22,22,30,palette.accent,676)
    text('Materiais: '..s.materials..' • Combustível: '..t.fuel..' • Energia: '..t.energy..'/20',22,76,16,palette.muted,676)
    for i,d in ipairs(T.stages) do
        local y=110+(i-1)*46
        rect(palette.panel,22,y,676,40,6)
        text(i..'. '..d.name,34,y+10,16,palette.text)
        text(i<=t.level and 'Instalado' or i==t.level+1 and 'Próxima tecnologia' or 'Bloqueado',380,y+11,14,i<=t.level and palette.accent or palette.muted,306,'right')
    end
    local function act(id)
        local ok,msg=sim.techAction(s,id); notice=msg or (ok and 'Ação concluída.' or '')
        if ok then save() end
        if s.dead==1 then screen='game' end
    end
    local d=T.next(s)
    if d then
        text(d.name..' • Abrigo '..d.shelter..' • Pesquisa '..t.research..'/'..d.points,22,355,16,palette.text,676)
        button(22,385,330,55,'Pesquisar','2 horas • requer oficina',function() act('research') end)
        button(366,385,332,55,'Instalar',d.cost..' materiais • 4 horas',function() act('build') end)
    else text('Todas as tecnologias recuperadas.',22,375,18,palette.accent) end
    if t.level>=2 then
        button(22,460,676,55,'Rede elétrica: '..(t.mode==1 and 'LIGADA' or 'DESLIGADA'),'Clique para alternar. Combustível sustenta a geração.',function() act('toggle') end)
    end
    if t.level>=1 then
        button(22,535,330,55,'Confeccionar casaco','3 materiais • 2 horas',function() act('coat') end)
        if t.level>=2 then button(366,535,332,55,'Recuperar colete','5 materiais + 2 energia',function() act('vest') end) end
    end
    text('Dias de geração: '..t.powered..' • Falhas: '..t.outages..' • Equipamentos: '..t.crafted,22,625,14,palette.muted,676)
    text('Combustível é encontrado em casas e mercados. A estação de água e a enfermaria utilizam energia diariamente. Painéis solares reduzem a dependência de combustível.',22,662,16,palette.muted,676)
    text(saveWarning~='' and saveWarning or notice,22,775,14,palette.danger,676)
    button(22,850,180,39,'Voltar',nil,function() screen='farm'; notice='' end)
end
local function animalsScreen()
    local s=state; local A=sim.animals; local a=s.animals
    text('CRIAÇÃO DE ANIMAIS',22,22,30,palette.accent)
    text('Instalações: '..a.pen..' / '..s.shelter..' • Materiais: '..s.materials,22,75,16,palette.muted,676)
    local function act(action,id)
        local ok,msg=sim.animalAction(s,action,id); notice=msg or (ok and 'Ação concluída.' or '')
        if ok then save() end
        if s.dead==1 then screen='game' end
    end
    button(22,110,676,55,'Ampliar instalações',(4+2*a.pen)..' materiais • 4h',function() act('pen') end)
    for i,d in ipairs(A.defs) do
        local id=i; local h=a.herds[i]; local y=190+(i-1)*255
        local f,w=A.needs(h,d)
        rect(palette.panel,22,y,676,240,8)
        text(d.name..' • '..A.count(h)..' / '..A.capacity(s,i),36,y+12,22,palette.accent,648)
        text('Fêmeas: '..h.female..' • Machos: '..h.male..' • Filhotes: '..h.young,36,y+50,16,palette.text,648)
        text('Saúde: '..h.health..'% • Consumo: '..math.max(0,f-s.farm.garden)..' alimentos + '..w..' águas/dia',36,y+81,14,palette.muted,648)
        text(d.product..' produzidos: '..h.output..' • Carne: '..h.meat..' • Reprodução: '..h.cycle..'/'..d.cycle,36,y+110,14,palette.muted,648)
        if h.young>0 then text('Maturação: '..h.age..'/'..d.mature..' dias',36,y+137,14,palette.muted) end
        button(36,y+168,314,55,'Comprar casal',d.cost..' materiais • caravana',function() act('buy',id) end)
        button(368,y+168,316,55,'Abater adulto','+'..d.meat..' alimentos',function() act('harvest',id) end)
    end
    text(saveWarning~='' and saveWarning or notice,22,725,14,palette.accent,676)
    text('Ovos, leite e carne entram no estoque de alimentos. A horta fornece parte da alimentação dos animais.',22,765,14,palette.muted,676)
    button(22,850,180,39,'Voltar',nil,function() screen='farm'; notice='' end)
end
local function settlementScreen()
    local s=state; local c=s.settlement; local S=sim.settlement
    text(c.founded==1 and ('MINHA COMUNIDADE: '..sim.urban.names[s.urban.tier]) or 'MEU ASSENTAMENTO',22,22,22,palette.accent,676)
    text('Vagas: '..sim.family.occupied(s)..' / '..sim.people.capacity(s)..' • Abrigo nível '..s.shelter,22,74,16,palette.muted)
    if c.founded==1 then button(480,60,218,40,'Governo',nil,function() screen='politics'; notice='' end) end
    local function act(action,id,value)
        local ok,msg=sim.settlementAction(s,action,id,value); notice=msg or (ok and 'Ação concluída.' or '')
        if ok then save() end
        if s.dead==1 or s.pending~=0 then screen='game' end
    end
    if c.founded==0 then
        text('Organize seus moradores para transformar o abrigo em uma comunidade.',22,135,18,palette.text,676)
        button(22,220,676,65,'Fundar assentamento','Abrigo nível 3 • 2 moradores • 8 materiais',function() act('found') end)
    else
        text('Materiais: '..s.materials..' • Defesas: '..c.defense..'/5 • Vigias: '..S.guard(s),22,105,16,palette.text)
        button(22,146,332,55,'Ampliar moradias ('..c.housing..'/5)',(5+2*c.housing)..' materiais • +2 vagas',function() act('housing') end)
        button(366,146,332,55,'Reforçar defesas', (4+c.defense)..' materiais • +1 defesa',function() act('defense') end)
        button(22,213,676,52,'Regra: '..S.policies[c.policy],'Clique para alternar. Reserva prioriza alimentos e água.',function() act('policy',nil,c.policy%#S.policies+1) end)
        button(22,277,676,52,'Procurar novos moradores','Abre um encontro se houver vaga.',function() act('recruit') end)
        text('DIVISÃO DE TAREFAS • ADULTOS',22,350,18,palette.accent)
        text('Livre = escolha automática',430,354,12,palette.muted,268,'right')
        local residents={}
        for _,n in ipairs(s.people) do if n.status=='camp' and n.age>=18 then residents[#residents+1]=n end end
        local maxpage=math.max(1,math.ceil(#residents/5)); campPage=math.min(campPage,maxpage)
        for i=(campPage-1)*5+1,math.min(campPage*5,#residents) do
            local n=residents[i]; local id=n.id; local y=385+((i-1)%5)*59
            button(22,y,676,54,n.name..' • '..n.job,'Função: '..S.roles[S.effectiveRole(s,id)]..(S.role(s,id)==1 and ' (auto)' or ' (manual)')..' • '..((sim.economy.get(s,id) or {}).credits or 0)..' créditos',function() act('assign',id,S.role(s,id)%#S.roles+1) end)
        end
        button(22,696,160,36,'Anterior',nil,function() campPage=math.max(1,campPage-1) end)
        button(538,696,160,36,'Próxima',nil,function() campPage=math.min(maxpage,campPage+1) end)
        text(campPage..' / '..maxpage,200,705,14,palette.muted,320,'center')
    end
    text(saveWarning~='' and saveWarning or notice,22,770,16,palette.accent,676)
    button(22,850,180,39,'Voltar',nil,function() screen='factions'; notice='' end)
    if c.founded==1 then button(220,850,478,39,'Desenvolvimento urbano',nil,function() screen='urban'; notice='' end) end
end

local function urbanScreen()
    local s=state; local U=sim.urban; local u=s.urban
    text('DESENVOLVIMENTO URBANO',22,22,30,palette.accent,676)
    text(U.names[u.tier]..' • População: '..U.population(s)..' • Materiais: '..s.materials,22,75,16,palette.text,676)
    text('Vagas: '..sim.family.occupied(s)..'/'..sim.people.capacity(s)..' • Bairros: '..u.districts..'/'..U.districtLimit(s),22,105,16,palette.muted,676)
    local function act(id)
        local ok,msg=sim.urbanAction(s,id); notice=msg or (ok and 'Ação concluída.' or '')
        if ok then save() end
        if s.dead==1 or s.pending~=0 then screen='game' end
    end
    local q=U.requirements(s)
    if q then
        rect(palette.panel,22,150,676,180,8)
        text('PRÓXIMO ESTÁGIO: '..U.names[u.tier+1],36,165,18,palette.accent,648)
        text('População '..q.population..' • Moradias '..q.housing..' • Defesa '..q.defense,36,199,16,palette.text,648)
        text('Escola '..q.school..' • Tecnologia '..q.tech..' • Materiais '..q.materials,36,225,16,palette.text,648)
        if q.districts then text('2 bairros, saneamento e posto de saúde',36,251,14,palette.muted,648) end
        text(U.ready(s) and 'Requisitos atingidos' or 'Requisitos pendentes',36,284,14,U.ready(s) and palette.accent or palette.gold,648)
        button(22,345,676,48,'Promover comunidade',nil,function() act('promote') end)
    else text('Estágio máximo atingido.',22,180,18,palette.accent,676) end
    if u.districts<U.districtLimit(s) then button(22,410,676,48,'Construir bairro residencial',(10+u.districts*4)..' materiais • +4 vagas',function() act('district') end) end
    for i,d in ipairs(U.services) do
        local y=480+(i-1)*70
        local id=d.id
        if u[id]==1 then text(d.name..' • Instalado',34,y+12,16,palette.accent,648)
        elseif u.tier>=d.tier then button(22,y,676,58,d.name,d.cost..' materiais',function() act(id) end)
        else text(d.name..' • Requer '..U.names[d.tier],34,y+12,16,palette.muted,648) end
    end
    text('Dias de serviços: '..u.serviceDays,22,710,14,palette.muted,676)
    text(saveWarning~='' and saveWarning or notice,22,780,14,palette.danger,676)
    button(22,850,180,39,'Voltar',nil,function() screen='settlement'; notice='' end)
end

local function schoolScreen()
    local s=state; local S=sim.school; local q=s.school
    text('ESCOLA DO ASSENTAMENTO',22,22,30,palette.accent,676)
    if s.settlement.founded~=1 then
        text('Funde um assentamento para construir uma escola.',22,130,18,palette.muted,676)
        button(22,220,676,58,'Meu assentamento',nil,function() navigate('settlement') end)
    else
        local pupils=S.pupils(s)
        text('Nível '..q.level..'/3 • Vagas '..S.capacity(s)..' • Alunos '..#pupils,22,76,18,palette.text,676)
        text('Conhecimento preservado: '..q.knowledge..'% • Aulas: '..q.days,22,104,16,palette.muted,676)
        local function act(id,value)
            local ok,msg=sim.schoolAction(s,id,value); notice=msg or (ok and 'Ação concluída.' or '')
            if ok then save() end
            if s.dead==1 or s.pending~=0 then screen='game' end
        end
        if q.level<3 then button(22,143,676,55,q.level==0 and 'Construir escola' or 'Ampliar escola',S.cost(s)..' materiais • +4 vagas • 4 horas',function() act('build') end) end
        if q.level>0 then
            local teacher=S.teacher(s)
            local options={0}
            for _,n in ipairs(s.people) do if n.status=='camp' and n.age>=18 and n.health>=50 then options[#options+1]=n.id end end
            button(22,215,676,55,'Professor: '..(teacher and teacher.name or 'Indisponível'),q.teacher==0 and 'Automático • clique para escolher' or 'Manual • clique para alternar',function()
                local index=1
                for i,id in ipairs(options) do if id==q.teacher then index=i end end
                act('teacher',options[index%#options+1])
            end)
            button(22,280,676,55,'Formação: '..S.focus[q.focus],'Clique para alternar a área de formação dos jovens de 14–17 anos.',function() act('focus',q.focus%#S.focus+1) end)
            text('Aulas em cinco dias da semana; o professor não exerce sua outra função nesses dias.',22,350,14,palette.muted,676)
            local maxpage=math.max(1,math.ceil(#pupils/6)); schoolPage=math.min(schoolPage,maxpage)
            for i=(schoolPage-1)*6+1,math.min(schoolPage*6,#pupils) do
                local p=pupils[i]; local y=405+((i-1)%6)*48
                local e=p.kind=='family' and s.family.children[p.id] or q.students[p.id]
                rect(palette.panel,22,y,676,44,6)
                text(p.name..' • '..p.age..' anos',34,y+5,16,palette.text,400)
                text('Educação '..(e and e.education or 0)..'%',430,y+8,14,palette.accent,256,'right')
            end
            if #pupils==0 then text('Ainda não há alunos elegíveis.',22,440,16,palette.muted,676,'center') end
            button(22,705,160,36,'Anterior',nil,function() schoolPage=math.max(1,schoolPage-1) end)
            button(538,705,160,36,'Próxima',nil,function() schoolPage=math.min(maxpage,schoolPage+1) end)
            text(schoolPage..' / '..maxpage,200,714,14,palette.muted,320,'center')
        end
    end
    text(saveWarning~='' and saveWarning or notice,22,780,14,palette.danger,676)
    button(22,850,180,39,'Voltar',nil,function() screen='game'; notice='' end)
end
local function politicsScreen()
    local s=state; local G=sim.politics; local q=s.politics
    text('GOVERNO',22,22,30,palette.accent)
    text('Liderança: '..G.leaderName(s),22,80,22,palette.text,676)
    text(G.isLeader(s) and 'Você ocupa o cargo.' or 'Você é um morador. O líder controla as decisões coletivas.',22,118,16,palette.muted,676)
    rect(palette.panel,22,175,676,155,8)
    text('Aprovação da sua candidatura: '..q.approval..'%',36,190,18,palette.accent)
    rect(palette.border,36,225,648,12,4); rect(palette.accent,36,225,648*q.approval/100,12,4)
    text('Próxima eleição: dia '..(q.election>0 and q.election or s.day+30),36,255,16,palette.text)
    text('Última votação: '..q.votes..' / '..q.total..' • Eleições: '..q.elections,36,283,14,palette.muted)
    local function act(action,value)
        local ok,msg=sim.politicsAction(s,action,value); notice=msg or (ok and 'Ação concluída.' or '')
        if ok then save() end
        if s.dead==1 then screen='game' end
    end
    button(22,360,676,58,'Reunir moradores','Aprovação +4 • uma vez por dia • 2h',function() act('meeting') end)
    text('Regra atual: '..G.laws[q.law],22,445,18,palette.text)
    if G.isLeader(s) then
        button(22,480,676,58,'Alterar regra política','Assembleia aberta ou conselho de emergência',function() act('law',q.law%#G.laws+1) end)
        button(22,560,676,58,'Renunciar ao cargo','Convoca eleição para o dia seguinte',function() screen='resign'; notice='' end)
    end
    text('As eleições ocorrem a cada 30 dias. Estoques, confiança e carisma influenciam os votos. A liderança não passa automaticamente aos filhos.',22,655,16,palette.muted,676)
    text(saveWarning~='' and saveWarning or notice,22,780,16,palette.accent,676)
    button(22,850,180,39,'Voltar',nil,function() screen='settlement'; notice='' end)
end
local function resignScreen()
    text('RENUNCIAR À LIDERANÇA?',22,100,30,palette.danger,676,'center')
    text('Você continuará vivendo no assentamento, mas perderá o controle das decisões administrativas até voltar ao cargo.',36,180,18,palette.text,648,'center')
    button(36,320,648,60,'Confirmar renúncia',nil,function()
        local ok,msg=sim.politicsAction(state,'resign'); notice=msg or ''; if ok then save() end
        screen=state.dead==1 and 'game' or 'politics'
    end)
    button(36,400,648,60,'Cancelar',nil,function() screen='politics'; notice='' end)
end
local function factionsScreen()
    local s=state; local F=sim.factions
    text('COMUNIDADES',22,22,30,palette.accent)
    text('Dia '..s.day,22,75,18,palette.muted)
    button(220,60,218,42,'Territórios',nil,function() screen='territory'; notice='' end)
    button(450,60,248,42,'Meu assentamento',nil,function() screen='settlement'; campPage=1; notice='' end)
    for i,d in ipairs(F.defs) do
        local id=i; local n=s.factions[i]
        button(22,118+(i-1)*65,676,58,d.name,n.known==1 and (F.status(n)..' • População '..n.population) or 'Contato não estabelecido',function() factionSelected=id; notice='' end)
    end
    local n=s.factions[factionSelected]; local d=F.defs[factionSelected]
    rect(palette.panel,22,330,676,410,8)
    text(d.name,36,348,22,palette.accent,648)
    local function act(action)
        local ok,msg=sim.factionAction(s,n.id,action); notice=msg or (ok and 'Ação concluída.' or '')
        if ok then save() end
        if s.dead==1 then screen='game' end
    end
    if n.known==0 then
        text('Você precisa estabelecer contato para conhecer os moradores e negociar.',36,390,16,palette.muted,648)
        button(36,450,648,55,'Estabelecer contato','3 horas',function() act('contact') end)
    else
        text('Liderança: '..F.leader(n)..' • '..d.specialty,36,386,16,palette.text,648)
        text('População: '..n.population..' • Defesa: '..n.defense..'/10',36,418,16,palette.text,648)
        text('Alimentos: '..n.food..' • Água: '..n.water,36,447,16,palette.text,648)
        text('Reputação: '..n.reputation..' • '..F.status(n),36,476,18,palette.accent,648)
        if n.population>0 then
            button(36,520,314,55,'Enviar ajuda','3 alimentos + 3 águas',function() act('aid') end)
            button(368,520,316,55,'Reforçar defesas','4 materiais',function() act('defense') end)
            if n.pact==0 then
                button(36,590,648,55,'Propor aliança','Reputação mínima 60',function() act('pact') end)
            else
                button(36,590,648,55,'Encerrar aliança','Perde 20 de reputação',function() act('withdraw') end)
                text('Apoio semanal se houver excedente.',36,665,14,palette.muted,648)
            end
        end
    end
    text(saveWarning~='' and saveWarning or notice,22,770,16,palette.accent,676)
    button(22,850,180,39,'Voltar',nil,function() screen='game'; notice='' end)
end
local function territoryScreen()
    local s=state; local T=sim.territory
    text('TERRITÓRIOS',22,22,30,palette.accent)
    text('Regiões de interesse das comunidades',22,75,16,palette.muted)
    for i,d in ipairs(T.defs) do
        local id=i; local n=s.territory.regions[i]
        local subtitle=T.visible(s,i) and (T.ownerName(n)..' • Tensão '..n.tension..'/100') or 'Estabeleça contato com uma comunidade vizinha.'
        button(22,115+(i-1)*65,676,58,d.name,subtitle,function() regionSelected=id; notice='' end)
    end
    local d=T.defs[regionSelected]; local n=s.territory.regions[regionSelected]
    rect(palette.panel,22,330,676,410,8)
    text(d.name,36,350,22,palette.accent,648)
    if T.visible(s,regionSelected) then
        text('Administração: '..T.ownerName(n),36,390,16,palette.text,648)
        text('Recurso: '..d.label..' • Tensão: '..n.tension..'/100',36,425,16,palette.text,648)
        text('Trégua: '..math.max(0,n.truce-s.day)..' dias • Disputas: '..n.disputes,36,460,16,palette.muted,648)
        local function act(action)
            local ok,msg=sim.territoryAction(s,regionSelected,action); notice=msg or (ok and 'Ação concluída.' or '')
            if ok then save() end
            if s.dead==1 then screen='game' end
        end
        if n.owner==4 then
            text('Rendimento: 3 unidades por semana.',36,505,16,palette.accent)
            button(36,550,648,55,'Devolver administração',nil,function() act('release') end)
        else
            button(36,510,648,55,'Mediar disputa','Reputação 20 com ambas • 4 alimentos + 4 águas',function() act('mediate') end)
            button(36,575,648,55,'Negociar administração','Duas alianças • tensão até 30 • 10 materiais',function() act('steward') end)
        end
        text('As disputas são resolvidas pela simulação regional.',36,680,14,palette.muted,648)
    else text('Ainda não há informações sobre esta região.',36,405,16,palette.muted,648) end
    text(saveWarning~='' and saveWarning or notice,22,770,16,palette.accent,676)
    button(22,850,180,39,'Voltar',nil,function() screen='factions'; notice='' end)
end
local function tradeScreen()
    local s=state; local T=sim.trade; local active=T.active(s)
    text('ESCAMBO',22,22,30,palette.accent)
    if active then
        text(T.name(s)..' • partida no dia '..s.trade.untilDay,22,75,18,palette.text,676)
        text('Os valores mudam conforme o estoque da caravana.',22,105,14,palette.muted,676)
        for i,g in ipairs(T.goods) do
            local y=145+(i-1)*47; local ask,bid=T.prices(s,g.id)
            rect(palette.panel,22,y,676,42,5)
            text(g.label,34,y+10,16,palette.text)
            text('Seu estoque: '..s[g.id]..'   Caravana: '..s.trade.stock[g.id]..'   Compra/Venda: '..ask..'/'..bid,205,y+12,12,palette.muted,480)
        end
        local give,take=T.goods[tradeGive],T.goods[tradeTake]
        text('ENTREGAR',22,350,14,palette.accent); text('RECEBER',370,350,14,palette.accent)
        button(22,376,328,55,give.label,'Clique para trocar o recurso',function() tradeGive=tradeGive%4+1; notice='' end)
        button(370,376,328,55,take.label,'Clique para trocar o recurso',function() tradeTake=tradeTake%4+1; notice='' end)
        button(22,452,100,42,'-1',nil,function() tradeQty=math.max(1,tradeQty-1) end)
        button(598,452,100,42,'+1',nil,function() tradeQty=math.min(10,tradeQty+1) end)
        text('Receber '..tradeQty..' unidade(s)',130,464,16,palette.text,460,'center')
        local cost,msg=T.quote(s,give.id,take.id,tradeQty)
        if cost then
            text('Entregue '..cost..' '..give.label..' e receba '..tradeQty..' '..take.label..'.',22,528,18,palette.accent,676,'center')
            if s[give.id]>=cost and s.dead==0 and s.pending==0 then
                button(22,590,676,60,'Confirmar escambo','A troca leva 1 hora.',function()
                    local ok,err=sim.tradeAction(s,give.id,take.id,tradeQty)
                    notice=err or (ok and 'Troca concluída.' or '')
                    if ok then save() end
                    if s.dead==1 then screen='game' end
                end)
            else text('Você não pode concluir esta troca.',22,590,16,palette.danger,676,'center') end
        else text(msg,22,528,16,palette.danger,676,'center') end
    else
        text('Não há comerciantes no abrigo.',22,120,22,palette.muted,676,'center')
        text('Próxima caravana prevista no dia '..s.trade.nextDay..'.',22,175,18,palette.text,676,'center')
    end
    button(22,650,676,48,'Rotas comerciais permanentes',nil,function() screen='routes'; notice='' end)
    text('Trocas realizadas: '..s.trade.deals..' • Caravanas recebidas: '..s.trade.visits,22,710,14,palette.muted,676)
    text(saveWarning~='' and saveWarning or notice,22,760,14,palette.accent,676)
    button(22,850,180,39,'Voltar',nil,function() screen='game'; notice='' end)
end
local function transportScreen()
    local s=state; local V=sim.transport; local q=s.transport
    text('VEÍCULOS E VIAGENS',22,22,30,palette.accent,676)
    text('Combustível compartilhado: '..s.tech.fuel..' • Materiais: '..s.materials,22,75,16,palette.text,676)
    local function act(action,id)
        local ok,msg=sim.vehicleAction(s,action,id)
        notice=msg or (ok and 'Ação concluída.' or '')
        if ok then save() end
        if s.dead==1 or s.pending~=0 then screen='game' end
    end
    button(22,110,676,40,q.selected==0 and 'A pé • selecionado' or 'Viajar a pé',nil,function() act('select',0) end)
    for i,d in ipairs(V.vehicles) do
        local id=i; local y=166+(i-1)*96
        rect(palette.panel,22,y,676,88,8)
        local status=q.found<i and 'Não localizado' or q.condition[i]==0 and 'A recuperar' or ('Condição: '..q.condition[i]..'%')
        text(d.name..(q.selected==i and ' • selecionado' or ''),36,y+9,18,palette.accent,648)
        text(status,36,y+37,14,palette.muted,300)
        if q.found>=i then
            if q.condition[i]==0 then
                button(348,y+35,334,43,'Recuperar • '..d.cost..' materiais',nil,function() act('recover',id) end)
            else
                button(348,y+35,156,43,'Selecionar',nil,function() act('select',id) end)
                button(514,y+35,168,43,'Reparar • 2 mat.',nil,function() act('repair',id) end)
            end
        end
    end
    text('EXPLORAÇÃO REGIONAL • IDA E VOLTA',22,468,18,palette.accent,676)
    for i,d in ipairs(V.regions) do
        local id=i; local y=502+(i-1)*77
        local trip,msg=V.quote(s,id)
        local site=s.sites[id]
        local sub=trip and (trip.hours..' h • Comb. '..trip.fuel..' • Estoque '..site.stock..'/'..sim.sites.defs[id].capacity..' • Risco '..math.max(5,trip.risk-s.skill)..'%') or msg
        button(22,y,676,65,d.name,sub,function()
            local ok,err=sim.travel(s,id)
            notice=err or (ok and 'Viagem concluída.' or '')
            if ok then save() end
            if s.dead==1 or s.pending~=0 then screen='game' end
        end)
    end
    text(saveWarning~='' and saveWarning or notice,22,780,14,palette.danger,676)
    button(22,850,180,39,'Voltar',nil,function() screen='game'; notice='' end)
end
local function routesScreen()
    local s=state; local R=sim.routes
    local labels={food='alimentos',water='águas'}
    text('ROTAS COMERCIAIS',22,22,30,palette.accent,676)
    text('Alimentos: '..s.food..' • Água: '..s.water..' • Materiais: '..s.materials,22,75,16,palette.text,676)
    text('Requer assentamento e aliança. Abertura: 4 materiais; cada viagem: 1 material.',22,106,14,palette.muted,676)
    for i,d in ipairs(R.defs) do
        local id=i; local q=s.routes.links[id]; local f=s.factions[id]
        local y=160+(i-1)*195
        rect(palette.panel,22,y,676,182,8)
        local title=f.known==1 and sim.factions.defs[id].name or 'Comunidade desconhecida'
        text(title,36,y+12,22,palette.accent,648)
        text('Enviar '..d.cost..' '..labels[d.give]..' • Receber '..d.amount..' '..labels[d.take],36,y+48,16,palette.text,648)
        local status=q.active==0 and (R.allowed(s,id) and 'Disponível' or 'Aliança necessária') or q.due>0 and ('Carga em trânsito • chegada dia '..q.due) or ('Próxima partida dia '..q.nextDay)
        text(status,36,y+76,14,palette.muted,648)
        if f.known==1 then text('Risco: '..R.risk(s,id)..' • Entregas: '..q.deliveries..' • Interrupções: '..q.failures,36,y+100,14,palette.muted,648) end
        button(36,y+128,648,42,q.active==1 and 'Encerrar rota' or 'Abrir rota',nil,function()
            local ok,msg=sim.routeAction(s,id,q.active==1 and 'close' or 'open')
            notice=msg or (ok and 'Ação concluída.' or '')
            if ok then save() end
            if s.dead==1 or s.pending~=0 then screen='game' end
        end)
    end
    text('As rotas respeitam reservas de ambos os lados. Tensão elevada pode atrasar a entrega.',22,754,14,palette.muted,676)
    text(saveWarning~='' and saveWarning or notice,22,803,14,palette.danger,676)
    button(22,850,180,39,'Voltar',nil,function() screen='trade'; notice='' end)
end
local function routineScreen()
    local s=state
    text('AVANÇAR TEMPO',22,22,30,palette.accent)
    text('Dia '..s.day..' • '..string.format('%02d:00',s.hour),22,75,18,palette.muted)
    text('O personagem vai comer, beber e dormir automaticamente. Moradores e filhos continuam vivendo normalmente.',22,130,18,palette.text,676)
    text('A produção do abrigo continua diariamente. A rotina para se faltar reserva, a saúde piorar ou surgir um evento familiar importante.',22,210,16,palette.muted,676)
    text('Estoque: '..s.food..' alimentos / '..s.water..' águas',22,290,18,palette.accent)
    local periods={{1,'1 dia'},{7,'1 semana'},{30,'1 mês (30 dias)'},{365,'1 ano (365 dias)'}}
    for i,v in ipairs(periods) do
        local days=v[1]
        button(22,330+(i-1)*65,676,55,v[2],'Avançar até '..days..' dias, com interrupções',function()
            local result,msg=sim.fastForward(s,days,stopTrade,stopTerritory)
            if result then
                notice='Passaram '..math.floor(result.hours/24)..'d '..result.hours%24..'h. '..result.reason
                if result.hours>0 then save() end
            else notice=msg or '' end
            if s.dead==1 or s.pending~=0 then screen='game' end
        end)
    end
    button(22,598,676,40,'Pausar em eventos comerciais: '..(stopTrade and 'SIM' or 'NÃO'),nil,function() stopTrade=not stopTrade end)
    button(22,647,676,40,'Pausar em mudanças territoriais: '..(stopTerritory and 'SIM' or 'NÃO'),nil,function() stopTerritory=not stopTerritory end)
    text(saveWarning~='' and saveWarning or notice,22,705,18,palette.accent,676)
    button(22,850,180,39,'Voltar',nil,function() screen='game'; notice='' end)
end
local function historyScreen()
    local s=state; local h=s.legacy.history
    text('LEGADO DA FAMÍLIA',22,22,30,palette.accent)
    text('Geração atual: '..sim.legacy.generation(s)..' • '..s.character.name,22,75,18,palette.text,676)
    local maxpage=math.max(1,math.ceil(#h/8)); historyPage=math.min(historyPage,maxpage)
    for i=(historyPage-1)*8+1,math.min(historyPage*8,#h) do
        local v=h[i]; local y=130+((i-1)%8)*68
        rect(palette.panel,22,y,676,61,6)
        text('Geração '..i..' • '..v.name,36,y+7,18,palette.accent,648)
        text('Falecimento aos '..v.age..' anos • Dia '..v.day,36,y+32,14,palette.muted)
    end
    if #h==0 then text('Nenhuma geração anterior registrada.',22,180,16,palette.muted,676,'center') end
    button(22,700,160,36,'Anterior',nil,function() historyPage=math.max(1,historyPage-1) end)
    button(538,700,160,36,'Próxima',nil,function() historyPage=math.min(maxpage,historyPage+1) end)
    text(historyPage..' / '..maxpage,200,710,14,palette.muted,320,'center')
    button(22,850,180,39,'Voltar',nil,function() screen='family'; notice='' end)
end
local function inheritScreen()
    local c=sim.family.get(state,childSelected)
    text('UMA NOVA VIDA',22,100,30,palette.accent,676,'center')
    text('Continuar como '..c.name..'? O abrigo, suprimentos e calendário permanecem. Você inicia uma nova ficha com os atributos e aprendizado do descendente.',36,180,18,palette.text,648,'center')
    button(36,320,648,60,'Confirmar sucessão',nil,function()
        local ok,msg=sim.succeed(state,c.id); notice=msg or ''
        if ok then save(); screen='game' else screen='family' end
    end)
    button(36,400,648,60,'Cancelar',nil,function() screen='family'; notice='' end)
end
local function healthScreen()
    local s=state; local C=sim.climate; local q=s.climate
    local w=C.weather(s.day,s.hour)
    text('SAÚDE E CLIMA',22,22,30,palette.accent)
    rect(palette.panel,22,80,676,160,8)
    text(w.season..' • '..w.label,36,96,22,palette.accent)
    text('Temperatura externa: '..w.temperature..' °C',36,132,18,palette.text)
    text(string.format('Temperatura corporal: %.1f °C • %s',q.body/10,C.status(q)),36,165,18,palette.text,648)
    text('Proteção térmica: +'..C.insulation(s)..' • Umidade da roupa: '..q.wet..'%',36,200,14,palette.muted,648)
    rect(palette.panel,22,265,676,150,8)
    text('Higiene: '..q.hygiene..'%',36,282,18,palette.accent)
    rect(palette.border,36,316,648,12,4); rect(palette.accent,36,316,648*q.hygiene/100,12,4)
    text(q.illness>0 and ('Mal-estar: '..q.illness..' horas de recuperação em boas condições') or 'Sem mal-estar ativo.',36,350,16,palette.text,648)
    if s.infected==1 then text('Infecção dos infectados: ativa.',36,380,14,palette.danger) end
    local function act(id)
        local ok,msg=sim.healthAction(s,id); notice=msg or (ok and 'Ação concluída.' or '')
        if ok then save() end
        if s.dead==1 then screen='game' end
    end
    button(22,440,676,58,'Cuidar da higiene','1 água • 1 hora',function() act('wash') end)
    button(22,510,676,58,'Tratar mal-estar','1 medicamento • reduz 24 horas de recuperação',function() act('treat') end)
    button(22,580,676,58,'Descansar no abrigo','8 horas • recuperação de energia e temperatura',function()
        local ok,msg=sim.act(s,'sleep'); notice=msg or ''; if ok then save() end
        if s.dead==1 then screen='game' end
    end)
    text('A chuva molha as roupas; frio e calor excessivos podem causar danos. A rotina automática cuida da higiene quando há água. O clima é fictício e sazonal.',22,672,16,palette.muted,676)
    text(saveWarning~='' and saveWarning or notice,22,775,14,palette.danger,676)
    button(22,850,180,39,'Voltar',nil,function() screen='game'; notice='' end)
end
local function gearScreen()
    local s=state; local G=sim.gear; local q=s.gear
    text('EQUIPAMENTOS',22,22,30,palette.accent)
    text('Munição: '..q.ammo..' • Materiais: '..s.materials..' • Vitórias: '..q.wins..'/'..q.encounters,22,75,16,palette.muted,676)
    local function act(action,id)
        local ok,msg=sim.gearAction(s,action,id); notice=msg or (ok and 'Ação concluída.' or '')
        if ok then save() end
        if s.dead==1 then screen='game' end
    end
    button(22,110,676,55,'Postura: '..G.stances[q.stance],'Clique para alternar a estratégia de exploração.',function() act('stance',q.stance%#G.stances+1) end)
    for i,d in ipairs(G.items) do
        local id=i; local y=185+(i-1)*105; local condition=q.condition[i]
        rect(palette.panel,22,y,676,96,8)
        text(d.name..(q[d.slot]==i and ' • Equipado' or ''),36,y+9,18,palette.accent,648)
        text(condition>0 and ('Condição: '..condition..'% • '..(d.slot=='armor' and 'Proteção ' or 'Poder ')..d.power) or 'Não disponível',36,y+35,14,palette.muted,648)
        if condition>0 then
            button(36,y+58,310,32,'Equipar',nil,function() act('equip',id) end)
            button(356,y+58,328,32,'Reparar ('..d.repair..' materiais)',nil,function() act('repair',id) end)
        end
    end
    text(saveWarning~='' and saveWarning or notice,22,725,14,palette.danger,676)
    text('Equipamentos se desgastam nos confrontos. Armas de fogo consomem munição. Novos itens podem ser encontrados durante a exploração.',22,765,14,palette.muted,676)
    button(22,850,180,39,'Voltar',nil,function() screen='game'; notice='' end)
end
local function storylogScreen()
    local s=state; local h=s.story.history
    text('HISTÓRICO DE ESCOLHAS',22,22,30,palette.accent)
    text('Últimos 24 acontecimentos da sua história.',22,80,16,palette.muted)
    local pages=math.max(1,math.ceil(#h/7)); storyPage=math.min(storyPage,pages)
    for i=1,7 do
        local entry=h[#h-(storyPage-1)*7-i+1]
        if entry then
            local e=sim.story.defs[entry.id]; local y=128+(i-1)*79
            rect(palette.panel,22,y,676,70,7)
            text('Dia '..entry.day..' • '..e.title,36,y+10,18,palette.accent,648)
            text(e.choices[entry.choice][1],36,y+39,14,palette.text,648)
        end
    end
    if #h==0 then text('Nenhuma escolha registrada.',22,200,16,palette.muted,676,'center') end
    button(22,710,160,40,'Mais recentes',nil,function() storyPage=math.max(1,storyPage-1) end)
    button(538,710,160,40,'Mais antigas',nil,function() storyPage=math.min(pages,storyPage+1) end)
    text(storyPage..' / '..pages,200,722,14,palette.muted,320,'center')
    button(22,850,180,39,'Voltar',nil,function() screen='game'; notice='' end)
end
local function breakupScreen()
    local n=sim.people.get(state,selected)
    text('ENCERRAR RELACIONAMENTO?',22,100,30,palette.danger,676,'center')
    text('Você deseja terminar seu relacionamento com '..n.name..'? A confiança e a afinidade serão afetadas.',36,180,18,palette.text,648,'center')
    button(36,300,648,60,'Confirmar separação',nil,function()
        local ok,msg=sim.interact(state,n.id,'breakup'); notice=msg or ''; if ok then save() end; screen='people'
    end)
    button(36,380,648,60,'Cancelar',nil,function() screen='people'; notice='' end)
end
function love.draw()
    local sw,sh=g.getDimensions(); scale=math.min(sw/W,sh/H); ox=(sw-W*scale)/2; oy=(sh-H*scale)/2
    g.clear(palette.bg); buttons={}; g.push(); g.translate(ox,oy); g.scale(scale)
    if type(state)=='table' and sim.story.pending(state) and screen~='menu' and screen~='create' and screen~='newconfirm' and screen~='storylog' then screen='game' end
    if screen=='menu' then menu() elseif screen=='newconfirm' then newconfirmScreen() elseif screen=='people' then peopleScreen() elseif screen=='create' then createScreen() elseif screen=='profile' then profileScreen() elseif screen=='breakup' then breakupScreen() elseif screen=='family' then familyScreen() elseif screen=='routine' then routineScreen() elseif screen=='farm' then farmScreen() elseif screen=='history' then historyScreen() elseif screen=='inherit' then inheritScreen() elseif screen=='trade' then tradeScreen() elseif screen=='factions' then factionsScreen() elseif screen=='settlement' then settlementScreen() elseif screen=='territory' then territoryScreen() elseif screen=='politics' then politicsScreen() elseif screen=='resign' then resignScreen() elseif screen=='animals' then animalsScreen() elseif screen=='storylog' then storylogScreen() elseif screen=='gear' then gearScreen() elseif screen=='health' then healthScreen() elseif screen=='tech' then techScreen() elseif screen=='school' then schoolScreen() elseif screen=='urban' then urbanScreen() elseif screen=='routes' then routesScreen() elseif screen=='transport' then transportScreen() else game() end
    g.pop()
end
function love.mousepressed(x,y,b,istouch)
    if b~=1 or istouch then return end
    x=(x-ox)/scale; y=(y-oy)/scale
    for _,v in ipairs(buttons) do
        if x>=v.x and x<=v.x+v.w and y>=v.y and y<=v.y+v.h then
            local before=type(state)=='table' and (state.dead==1 or state.pending~=0 or sim.story.pending(state))
            sound.play('click'); v.fn()
            if not before and type(state)=='table' and (state.dead==1 or state.pending~=0 or sim.story.pending(state)) then sound.play('alert') end
            return
        end
    end
end
function love.touchpressed(id,x,y)
    love.mousepressed(x,y,1)
end
function love.keypressed(k)
    if k=='f5' and type(state)=='table' and screen~='create' and screen~='newconfirm' and screen~='menu' then save(); return end
    if screen=='game' and type(state)=='table' and state.dead==0 and state.pending==0 and not sim.story.pending(state) then
        local index=tonumber(k)
        if index and index>=1 and index<=#ui.tabs then activeTab=index; notice=''; return end
    end
    if screen=='create' and k=='backspace' then
        local b=utf8.offset(draft.name,-1); if b then draft.name=draft.name:sub(1,b-1) end
    elseif k=='escape' then
        if screen=='storylog' or screen=='gear' or screen=='health' or screen=='school' or screen=='transport' then screen='game'; notice=''
        elseif screen=='routes' then screen='trade'; notice=''
        elseif screen=='animals' or screen=='tech' then screen='farm'; notice=''
        elseif screen=='resign' then screen='politics'; notice=''
        elseif screen=='politics' or screen=='urban' then screen='settlement'; notice=''
        elseif screen=='settlement' or screen=='territory' then screen='factions'; notice=''
        elseif screen=='history' or screen=='inherit' then screen='family'; notice=''
        elseif screen=='breakup' then screen='people'; notice=''
        elseif screen=='people' or screen=='profile' or screen=='family' or screen=='routine' or screen=='farm' or screen=='trade' or screen=='factions' then screen='game'; notice=''
        elseif screen=='create' or screen=='newconfirm' then screen='menu'; notice=''
        elseif screen=='game' then save(); screen='menu'; notice='' end
    end
end
