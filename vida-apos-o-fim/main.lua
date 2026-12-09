local sim=require('sim')
local g=love.graphics
local W,H=720,900
local state,screen,notice='','menu',''
local buttons,fonts={},{}
local selected,page=1,1
local scale,ox,oy=1,0,0
local palette={bg={.075,.09,.10},panel={.12,.145,.155},border={.23,.27,.28},text={.91,.93,.90},muted={.60,.66,.65},accent={.69,.79,.53},danger={.9,.48,.40}}
local function col(c) g.setColor(c) end
local function rect(c,x,y,w,h,r) col(c); g.rectangle('fill',x,y,w,h,r or 0,r or 0) end
local function text(t,x,y,size,c,w,align)
    g.setFont(fonts[size or 16]); col(c or palette.text)
    if w then g.printf(t,x,y,w,align or 'left') else g.print(t,x,y) end
end
local function button(x,y,w,h,title,sub,fn)
    local mx,my=love.mouse.getPosition(); mx=(mx-ox)/scale; my=(my-oy)/scale
    local hover=mx>=x and mx<=x+w and my>=y and my<=y+h
    rect(hover and {.24,.30,.24} or palette.panel,x,y,w,h,7)
    col(hover and palette.accent or palette.border); g.rectangle('line',x,y,w,h,7,7)
    text(title,x+12,y+8,16,palette.text,w-24)
    if sub then text(sub,x+12,y+28,12,palette.muted,w-24) end
    buttons[#buttons+1]={x=x,y=y,w=w,h=h,fn=fn}
end
local function save()
    if type(state)=='table' then return love.filesystem.write('save.txt',sim.encode(state)) end
end
local function start(i) state=sim.new(i); screen='game'; notice=''; save() end
local function action(id,choice)
    local ok,msg
    if choice then ok,msg=sim.choose(state,id) else ok,msg=sim.act(state,id) end
    notice=msg or ''; if ok then save() end
end
function love.load()
    love.graphics.setDefaultFilter('linear','linear')
    math.randomseed(os.time())
    for _,s in ipairs({12,14,16,18,22,30,38}) do fonts[s]=g.newFont(s) end
end
local function bar(label,value,x,y,color)
    text(label,x,y,14,palette.muted); text(tostring(math.floor(value))..'%',x,y,14,palette.text,208,'right')
    rect({.23,.26,.27},x,y+22,208,7,3); rect(color,x,y+22,208*value/100,7,3)
end
local function menu()
    text('VIDA APÓS O FIM',36,90,38,palette.accent,648,'center')
    text('Um RPG de sobrevivência e escolhas',36,150,18,palette.muted,648,'center')
    text('O mundo acabou. Sua vida ainda não.',36,225,22,palette.text,648,'center')
    text('Escolha quem você era antes da queda.',36,277,16,palette.muted,648,'center')
    if love.filesystem.getInfo('save.txt') then text('Uma nova partida substitui o salvamento anterior.',36,302,12,palette.danger,648,'center') end
    local subs={'Mais materiais e experiência técnica','Mais medicamentos para os primeiros dias','Mais alimentos e água para começar'}
    for i,o in ipairs(sim.origins) do
        local index=i
        button(120,330+(i-1)*78,480,64,o.name,subs[i],function() start(index) end)
    end
    if love.filesystem.getInfo('save.txt') then
        button(120,584,480,62,'Continuar partida','Carregar o último salvamento',function()
            local s=sim.decode(love.filesystem.read('save.txt')); if s then state=s; screen='game'; notice='' else notice='Não foi possível ler o salvamento.' end
        end)
    end
    text('PROTÓTIPO 0.2  /  LÖVE 2D',36,845,12,palette.muted,648,'center')
    text(notice,36,690,16,palette.danger,648,'center')
end
local function game()
    local s=state
    text('VIDA APÓS O FIM',22,14,22,palette.accent)
    text(string.format('DIA %d  /  %02d:00',s.day,s.hour),380,18,18,palette.text,318,'right')
    text(s.origin..'  •  '..s.age..' anos  •  Abrigo nível '..s.shelter,22,46,14,palette.muted)
    rect(palette.panel,22,77,676,132,8)
    bar('Saúde',s.health,34,90,{.80,.38,.35}); bar('Saciedade',s.hunger,256,90,{.82,.66,.36}); bar('Hidratação',s.thirst,478,90,{.35,.63,.83})
    bar('Energia',s.energy,34,143,{.55,.75,.44}); bar('Moral',s.morale,256,143,{.65,.52,.76})
    text('Sobrevivência',478,143,14,palette.muted); text('Nível '..s.skill..' / 10',478,165,16,palette.accent)
    if s.infected==1 then text('INFECTADO',478,185,12,palette.danger) end
    local resources={{'Alimento',s.food},{'Água',s.water},{'Remédio',s.medicine},{'Materiais',s.materials}}
    for i,v in ipairs(resources) do local x=22+(i-1)*171; rect(palette.panel,x,221,163,58,6); text(v[1],x+10,229,12,palette.muted); text(tostring(v[2]),x+10,245,22,palette.text) end
    text('Moradores: '..sim.people.count(s)..' / '..sim.people.capacity(s),22,292,14,palette.muted)
    button(430,284,268,35,'Sobreviventes ('..#s.people..')',nil,function() screen='people'; page=1; notice='' end)
    if s.dead==1 then
        rect(palette.panel,22,326,676,300,8); text('FIM DA SUA HISTÓRIA',38,363,30,palette.danger,644,'center')
        text('Você sobreviveu até o dia '..s.day..'.',38,420,18,palette.text,644,'center')
        button(120,489,480,58,'Voltar ao início',nil,function() screen='menu'; notice='' end)
    elseif s.pending==1 then
        rect(palette.panel,22,326,676,300,8); text('ENCONTRO INESPERADO',36,340,22,palette.accent)
        local n=sim.people.get(s,s.encounter)
        text(n.name..', '..n.age..' anos • '..n.job..' • '..n.trait..'\nConfiança: '..n.trust..'%. Você encontra essa pessoa durante a exploração.',36,378,16,palette.text,648)
        button(36,438,648,50,'Convidar para o abrigo','Consumo diário de alimento e água',function() action('invite',true) end)
        button(36,495,648,50,'Compartilhar alimento','Consome 1 alimento',function() action('share',true) end)
        button(36,552,648,50,'Seguir sozinho',nil,function() action('leave',true) end)
    else
        text('O QUE VOCÊ VAI FAZER?',22,323,18,palette.accent)
        for i,a in ipairs(sim.actions) do
            local x=22+((i-1)%2)*344; local y=352+math.floor((i-1)/2)*55; local id=a[1]
            button(x,y,332,50,a[2],a[3],function() action(id,false) end)
        end
    end
    text(notice,22,632,14,palette.danger,676)
    rect(palette.panel,22,659,676,178,8); text('DIÁRIO DE SOBREVIVÊNCIA',34,670,14,palette.accent)
    local y=695
    for i=1,math.min(#s.log,5) do
        local _,lines=fonts[14]:getWrap(s.log[i],650); local h=#lines*17
        if y+h>830 then break end
        text(s.log[i],34,y,14,i==1 and palette.text or palette.muted,650); y=y+h+5
    end
    button(22,850,160,39,'Menu',nil,function() save(); screen='menu'; notice='' end)
    text('Salvamento automático após cada ação',195,861,12,palette.muted,503,'right')
end
local function peopleScreen()
    local s=state
    text('SOBREVIVENTES',22,20,30,palette.accent)
    text('Moradores: '..sim.people.count(s)..' / '..sim.people.capacity(s)..'   •   Conhecidos: '..#s.people,22,65,16,palette.muted)
    local count=#s.people
    local maxpage=math.max(1,math.ceil(count/6)); page=math.min(page,maxpage)
    for i=(page-1)*6+1,math.min(page*6,count) do
        local n=s.people[i]; local id=n.id
        local status=({camp='Abrigo',away='Fora do abrigo',dead='Falecido'})[n.status]
        button(22,105+((i-1)%6)*58,676,53,n.name..' • '..n.age..' anos',n.job..' / '..status..' / Confiança '..n.trust..'%',function() selected=id; notice='' end)
    end
    button(22,460,160,36,'Anterior',nil,function() page=math.max(1,page-1) end)
    button(538,460,160,36,'Próxima',nil,function() page=math.min(maxpage,page+1) end)
    text(page..' / '..maxpage,200,469,14,palette.muted,320,'center')
    local n=sim.people.get(s,selected)
    if n then
        rect(palette.panel,22,511,676,278,8)
        text(n.name..' • '..n.job,36,524,22,palette.accent)
        text('Personalidade: '..n.trait..'  /  Saúde: '..n.health..'%  /  Habilidade: '..n.skill,36,558,14,palette.text,648)
        text('Relação: '..(n.bond==1 and 'Amizade' or 'Conhecido'),36,582,16,palette.muted)
        if n.status=='camp' and s.dead==0 and s.pending==0 then
            local function interact(a) local ok,msg=sim.interact(s,n.id,a); notice=msg or ''; if ok then save() end end
            button(36,620,314,55,'Conversar','2 horas',function() interact('talk') end)
            button(368,620,316,55,'Cuidar','1 medicamento',function() interact('help') end)
            button(36,685,648,55,'Construir amizade','Requer 65% de confiança',function() interact('friend') end)
        end
    else text('Explore para encontrar outros sobreviventes.',22,540,16,palette.muted,676,'center') end
    text(notice,22,803,14,palette.danger,676)
    button(22,850,180,39,'Voltar',nil,function() screen='game'; notice='' end)
end
function love.draw()
    local sw,sh=g.getDimensions(); scale=math.min(sw/W,sh/H); ox=(sw-W*scale)/2; oy=(sh-H*scale)/2
    g.clear(palette.bg); buttons={}; g.push(); g.translate(ox,oy); g.scale(scale)
    if screen=='menu' then menu() elseif screen=='people' then peopleScreen() else game() end
    g.pop()
end
function love.mousepressed(x,y,b)
    if b~=1 then return end
    x=(x-ox)/scale; y=(y-oy)/scale
    for _,v in ipairs(buttons) do if x>=v.x and x<=v.x+v.w and y>=v.y and y<=v.y+v.h then v.fn(); return end end
end
function love.keypressed(k) if k=='escape' then if screen=='people' then screen='game'; notice='' elseif screen=='game' then save(); screen='menu'; notice='' end end end
