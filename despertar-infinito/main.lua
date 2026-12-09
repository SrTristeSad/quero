local P=require("src.progression")
local A=require("src.awakening")
local D=require("src.portals")
local C=require("src.combat")
local E=require("src.equipment")
local G=require("src.guilds")
local F=require("src.economy")
local City=require("src.cities")
local S=require("src.social")
local R=require("src.romance")
local Family=require("src.family")
local Life=require("src.lifecycle")
local Save=require("src.save")
local slot,slotMenu,slotRows,saveError=nil,true,{},nil
local succession,lifeEvent,generation=nil,nil,1
local families,familyScreen,familyIndex,familyEvent
familyIndex=1
local romanceScreen
local romanceTarget,romanceIndex=1,1
local socialScreen
local socialTarget,socialIndex=1,1
local cities,cityScreen
local cityIndex=1
local market,careerScreen
local careerIndex=1
local player,npcs,message,world,selected,battle,shop,guilds,guildScreen
local guildIndex=1
local teamMode=false
local function people()
    local list={player};for _,npc in ipairs(npcs) do list[#list+1]=npc end;return list
end
local shopIndex=1
local battleChoices={{"Atacar","attack"},{"Usar habilidade","skill"},{"Defender / recuperar mana","guard"},{"Fugir","flee"}}
local choices={
    {"Tentar despertar","awaken"},{"Treinar","train"},{"Trabalhar","work"},
    {"Entrar no portal","raid"},{"Reavaliar rank","evaluate"},
    {"Aprender habilidade","learn"},{"Avancar um mes","wait"},{"Loja e oficina","shop"},{"Guildas e equipes","guild"},{"Vida profissional","career"}
}
local function tick(used)
    used=used or {}
    for _,npc in ipairs(npcs) do
        if not used[npc] and not npc.fatalCause then
            if not npc.awakened and love.math.random(1,100)<=15 then P.awaken(npc,love.math.random) end
            F.bestJob(npc)
            City.auto(cities,npc)
            if npc.awakened then E.auto(npc) end
            F.tradeNPC(market,npc)
            if npc.awakened and npc.rank and not npc.guildId and love.math.random(1,100)<=25 then
                G.join(guilds,npc,love.math.random(1,2),people())
            end
            local portal=D.choose(world,npc)
            if portal and love.math.random(1,100)<=50 then
                local allies=G.team(npc,npcs,function(a) return D.allowed(a,portal) end,used)
                local ok=D.raid(world,npc,portal.id,love.math.random,allies)
                if ok then
                    for _,a in ipairs(allies) do P.act(a,"wait");used[a]=true end
                end
                P.act(npc,"wait")
            else
                local acts=npc.awakened and {"train","work"} or {"work","wait"}
                local action=acts[love.math.random(1,#acts)]
                if action=="work" then F.work(npc,City.salaryFactor(cities,npc)) else P.act(npc,action) end
            end
            used[npc]=true
        end
        if npc.awakened and npc.months%6==0 then P.evaluate(npc) end
    end
    D.tick(world,love.math.random)
    City.tick(cities,world)
    local livingNPCs={}
    for _,npc in ipairs(npcs) do if not npc.fatalCause then livingNPCs[#livingNPCs+1]=npc end end
    R.tick(livingNPCs,world.month,love.math.random)
    S.tick(livingNPCs,world.month,love.math.random)
    -- Married NPCs may relocate to their spouse, without moving the player.
    for _,npc in ipairs(livingNPCs) do
        if R.status(npc)=="Casado" then
            for _,partner in ipairs(livingNPCs) do
                if partner.socialId==npc.partnerId and npc.socialId>partner.socialId and npc.cityId~=partner.cityId then
                    City.travel(cities,npc,partner.cityId)
                end
            end
        end
    end
    Family.auto(families,livingNPCs,world.month,love.math.random)
    local living={}
    for _,p in ipairs(people()) do if not p.fatalCause then living[#living+1]=p end end
    local grown,events=Family.tick(families,living,world.month,love.math.random)
    if #events>0 then familyEvent=events[#events] end
    for _,person in ipairs(living) do
        City.settle(cities,person)
        F.settle(person,City.cost(cities,person)+Family.cost(families,person))
    end
    for _,adult in ipairs(grown) do F.init(adult);City.init(adult);npcs[#npcs+1]=adult end
    F.tick(market,love.math.random)
    local deaths=Life.sweep(families,guilds,people(),world.month,love.math.random)
    if #deaths>0 then lifeEvent=deaths[#deaths] end
    for i=#npcs,1,-1 do if npcs[i].dead then table.remove(npcs,i) end end
    socialTarget=math.max(1,math.min(socialTarget,#npcs))
    romanceTarget=math.max(1,math.min(romanceTarget,#npcs))
    if player.dead then
        succession={previous=player.name,age=player.age,cause=player.deathCause,heir=nil}
        local heir=Life.heir(player,npcs,{})
        if heir then succession.heir=heir end
    end
    selected=math.max(1,math.min(selected,#world.open))
end
local function combatAction(action)
    local ok,msg=C.step(battle,action,love.math.random)
    if not ok then battle.log=msg;return end
    if battle.status~="active" then
        local _,result=D.finish(world,battle,love.math.random)
        message=result
        local used={}
        for _,ally in ipairs(battle.team) do P.act(ally.person,"wait");used[ally.person]=true end
        battle=nil
        P.act(player,"wait")
        tick(used)
    end
end
local function advance(action)
    if succession then return end
    if (action=="social" or action=="romance") and #npcs==0 then message="Nao ha outros adultos disponiveis.";return end
    if action=="family" then familyScreen=true;familyIndex=1;return
    elseif action=="romance" then romanceScreen=true;romanceTarget=1;romanceIndex=1;return
    elseif action=="social" then socialScreen=true;socialTarget=1;socialIndex=1;return
    elseif action=="city" then cityScreen=true;cityIndex=1;return
    elseif action=="career" then careerScreen=true;careerIndex=1;return
    elseif action=="guild" then guildScreen=true;guildIndex=1;return
    elseif action=="shop" then shop=true;shopIndex=1;message="Escolha um item ou material.";return
    elseif action=="evaluate" then
        local rank=P.evaluate(player)
        message=rank and ("Rank oficial: "..rank) or "Voce ainda nao despertou."
        return
    elseif action=="awaken" then
        if player.awakened then message="Voce ja despertou."; return end
        if love.math.random(1,100)<=35 then
            local _,msg=P.awaken(player,love.math.random);message=msg
        else message="O despertar nao aconteceu neste mes." end
        P.act(player,"wait")
    elseif action=="raid" then
        local d=world.open[selected]
        local allies=teamMode and G.team(player,npcs,function(a) return D.allowed(a,d) end) or {}
        local session,reason=D.start(world,player,d and d.id,allies)
        if not session then message=reason;return end
        battle=session
        return
    elseif action=="learn" then
        if not player.awakened then message="Desperte primeiro.";return end
        local names=A.available(player)
        if #names==0 then message="Todas as habilidades conhecidas.";return end
        if player.money<100 then message="O aprendizado custa 100 creditos.";return end
        local name=names[love.math.random(1,#names)]
        A.learn(player,name)
        player.activeAbility=name
        player.money=player.money-100
        P.act(player,"wait")
        message="Aprendeu: "..name
    elseif action=="work" then
        local ok,msg=F.work(player,City.salaryFactor(cities,player));message=msg
        if not ok then return end
    else
        if not P.act(player,action) then message="Atividade indisponivel antes do despertar.";return end
        message="Um mes passou. O mundo tambem evoluiu."
    end
    tick()
end
local function resetScreens()
    shop=false;guildScreen=false;careerScreen=false;cityScreen=false;socialScreen=false;romanceScreen=false;familyScreen=false
    shopIndex=1;guildIndex=1;careerIndex=1;cityIndex=1;socialTarget=1;socialIndex=1;romanceTarget=1;romanceIndex=1;familyIndex=1
end
local function newGame()
    resetScreens();succession=nil;battle=nil;lifeEvent=nil;familyEvent=nil;generation=1;teamMode=false
    player=P.new("Jogador",{civilian=true})
    npcs={P.new("Lia",{civilian=true}),P.new("Caio",{civilian=true}),P.new("Nina",{civilian=true})}
    P.awaken(npcs[2],love.math.random)
    guilds=G.new()
    market=F.new()
    cities=City.new()
    for i,person in ipairs(people()) do F.init(person);City.init(person);S.init(person,i,love.math.random);Family.init(person) end
    families=Family.new(#npcs+2)
    npcs[2].cityId=2;npcs[3].cityId=3
    R.init(npcs[1],"Feminino","Todos")
    R.init(npcs[2],"Masculino",R.preferences[love.math.random(1,4)])
    R.init(npcs[3],"Feminino",R.preferences[love.math.random(1,4)])
    world=D.new(love.math.random)
    world.cityIds={1,2,3}
    world.mortality=true
    D.spawn(world,love.math.random,1).cityId=1
    D.spawn(world,love.math.random,2)
    selected=1
    message="Sua vida comeca antes do despertar."
end
local function snapshot()
    return {version=Save.version,player=player,npcs=npcs,world=world,market=market,cities=cities,guilds=guilds,families=families,
        generation=generation,succession=succession,battle=battle,teamMode=teamMode,selected=selected,lifeEvent=lifeEvent,
        familyEvent=familyEvent,message=message,rng=love.math.getRandomState()}
end
local function persist()
    if not slot or slotMenu then return true end
    local ok,err=Save.write(love.filesystem,slot,snapshot())
    saveError=not ok and tostring(err) or nil
    return ok
end
local function refreshSlots()
    slotRows={}
    for i=1,Save.slots do
        local s,reason=Save.load(love.filesystem,i)
        slotRows[i]=s and {label=s.player.name.." | "..s.player.age.." anos | Mes "..s.world.month.." | Geracao "..s.generation} or {label=reason}
    end
end
local function openSlot(i)
    local state,reason=Save.load(love.filesystem,i)
    if state then
        local ok=pcall(love.math.setRandomState,state.rng)
        if not ok then saveError="Estado aleatorio incompativel.";return end
        resetScreens()
        player,npcs,world,market,cities,guilds,families=state.player,state.npcs,state.world,state.market,state.cities,state.guilds,state.families
        generation,succession,battle=state.generation,state.succession,state.battle
        teamMode=state.teamMode or false
        selected=math.max(1,math.min(state.selected or 1,#world.open))
        lifeEvent,familyEvent,message=state.lifeEvent,state.familyEvent,state.message or "Partida carregada."
    elseif reason=="Vazio" then newGame()
    else saveError=reason;return end
    slot=i;slotMenu=false;saveError=nil;persist()
end
local function openMenu()
    if not persist() then return end
    slotMenu=true;slot=nil;refreshSlots()
end
function love.load()
    love.filesystem.setIdentity("despertar-infinito")
    love.window.setMode(1020,720,{resizable=true,minwidth=960,minheight=700})
    love.window.setTitle("Despertar Infinito")
    love.graphics.setFont(love.graphics.newFont(16))
    refreshSlots()
end
local function status(p)
    return p.awakened and string.format("Nivel %d | Rank %s",p.level,p.rank or "Nao avaliado") or "Civil"
end
local function bar(g,x,y,w,value,total,color)
    g.setColor(0.18,0.23,0.32);g.rectangle("fill",x,y,w,12,4,4)
    g.setColor(color[1],color[2],color[3]);g.rectangle("fill",x,y,w*math.max(0,value/total),12,4,4)
end
local function drawBattle(g)
    local b=battle
    local e=b.enemies[b.index]
    g.clear(0.07,0.09,0.13);g.setColor(0.9,0.94,1)
    g.print("EXPEDICAO | Portal #"..b.portalId.." | Turno "..b.turn,20,20)
    g.print("Jogador | HP "..b.hp.."/"..b.maxHp,20,74)
    bar(g,20,100,350,b.hp,b.maxHp,{0.24,0.73,0.42})
    g.setColor(0.9,0.94,1);g.print("Mana "..b.mana.."/"..b.maxMana,20,128)
    bar(g,20,154,350,b.mana,b.maxMana,{0.30,0.56,0.92})
    g.setColor(0.9,0.94,1);g.print("Inimigo "..b.index.."/"..#b.enemies.." | "..e.name,460,74)
    g.print("HP "..e.hp.."/"..e.maxHp,460,104)
    bar(g,460,130,350,e.hp,e.maxHp,{0.88,0.36,0.35})
    g.setColor(0.9,0.94,1);g.print("Habilidade ativa: "..(player.activeAbility or "Nenhuma"),20,196)
    for i,c in ipairs(battleChoices) do
        local y=240+(i-1)*48
        g.setColor(0.17,0.23,0.34);g.rectangle("fill",20,y,350,40,5,5)
        g.setColor(1,1,1);g.print(i..". "..c[1],30,y+10)
    end
    g.setColor(0.9,0.94,1);g.printf(b.log,20,470,g.getWidth()-40)
    g.print("O calendario fica pausado durante a expedicao.",20,550)
    for i,a in ipairs(b.team) do
        g.print(string.format("%s | HP %d/%d | MP %d/%d",a.person.name,a.hp,a.maxHp,a.mana,a.maxMana),460,200+i*32)
    end
end
local function shopAction()
    local item=E.catalog[shopIndex]
    local ok,msg
    if item then
        if player.gear and player.gear[item.id] then ok,msg=E.equip(player,item.id)
        elseif item.recipe then ok,msg=E.craft(player,item.id)
        else ok,msg=E.buy(player,item.id) end
    else
        local material=E.materials[shopIndex-#E.catalog]
        if material then ok,msg=F.sell(market,player,material.name,1)
        else
            material=E.materials[shopIndex-#E.catalog-#E.materials]
            if material then ok,msg=F.buy(market,player,material.name,1) end
        end
    end
    message=msg or "Acao indisponivel."
end
local function drawShop(g)
    g.clear(0.07,0.09,0.13);g.setColor(0.9,0.94,1)
    g.print("LOJA E OFICINA | Creditos: "..player.money,20,20)
    g.print("Setas / Enter ou clique | Esc: voltar",20,50)
    for i,item in ipairs(E.catalog) do
        local owned=player.gear and player.gear[item.id]
        local equipped=(player.equipment or {})[item.slot]==item.id
        local parts={}
        for name,count in pairs(item.recipe or {}) do parts[#parts+1]=count.." "..name end
        table.sort(parts)
        local cost=item.price and (item.price.." cr") or (item.fee.." cr + "..table.concat(parts,", "))
        local state=equipped and "Equipado" or (owned and "Equipar" or cost)
        local y=80+(i-1)*43
        g.setColor(shopIndex==i and 0.28 or 0.15,0.23,0.34)
        g.rectangle("fill",20,y,g.getWidth()-40,38,4,4)
        g.setColor(1,1,1)
        g.print(item.name.." | "..item.rarity.." | "..state,30,y+3)
        g.print(string.format("ATQ +%d  DEF +%d  HP +%d  MP +%d",item.attack or 0,item.defense or 0,item.hp or 0,item.mana or 0),30,y+20)
    end
    for i,mat in ipairs(E.materials) do
        local y=350+(i-1)*39
        local sell=#E.catalog+i
        local buy=sell+#E.materials
        local w=(g.getWidth()-60)/2
        g.setColor(shopIndex==sell and 0.28 or 0.15,0.23,0.34)
        g.rectangle("fill",20,y,w,34,4,4)
        g.setColor(1,1,1)
        g.print(mat.name.." | Vender "..F.quote(market,mat.name,false).." cr | Seu: "..((player.inventory or {})[mat.name] or 0),30,y+8)
        g.setColor(shopIndex==buy and 0.28 or 0.15,0.23,0.34)
        g.rectangle("fill",40+w,y,w,34,4,4)
        g.setColor(1,1,1)
        g.print(mat.name.." | Comprar "..F.quote(market,mat.name,true).." cr | Loja: "..market.goods[mat.name].stock,50+w,y+8)
    end
    local b=E.bonuses(player)
    g.setColor(0.9,0.94,1)
    g.print(string.format("Bonus equipados: ATQ +%d | DEF +%d | HP +%d | MP +%d",b.attack,b.defense,b.hp,b.mana),20,540)
    g.printf(message,20,570,g.getWidth()-40)
    g.setColor(0.17,0.23,0.34);g.rectangle("fill",20,620,160,35,4,4)
    g.setColor(1,1,1);g.print("Voltar",30,628)
end
local function guildActions()
    local rows={}
    for _,g in ipairs(guilds.list) do
        local entry=g
        rows[#rows+1]={label="Entrar: "..entry.name.." | "..#G.members(entry,people()).."/"..G.maxMembers,run=function() return G.join(guilds,player,entry.id,people()) end}
    end
    rows[#rows+1]={label="Fundar guilda (250 creditos)",run=function() return G.found(guilds,player,"Guilda de "..player.name) end}
    rows[#rows+1]={label="Sair da guilda",run=function() return G.leave(guilds,player,people()) end}
    for _,npc in ipairs(npcs) do
        local target=npc
        rows[#rows+1]={label="Convidar: "..target.name,run=function() return G.recruit(guilds,player,target,people(),love.math.random) end}
    end
    rows[#rows+1]={label="Modo de expedicao: "..(teamMode and "Equipe" or "Solo"),run=function() teamMode=not teamMode;return true,teamMode and "Equipe ativada." or "Modo solo." end}
    rows[#rows+1]={label="Voltar",run=function() guildScreen=false;return true,"" end}
    return rows
end
local function guildAction(index)
    local row=guildActions()[index]
    if row then local _,msg=row.run();message=msg;guildIndex=math.min(index,#guildActions()) end
end
local function drawGuild(g)
    g.clear(0.07,0.09,0.13);g.setColor(0.9,0.94,1)
    local current=G.find(guilds,player.guildId)
    g.print("GUILDAS | "..(current and current.name or "Sem guilda").." | Creditos: "..player.money,20,20)
    g.print("Setas / Enter ou clique | Esc: voltar | Aliados precisam de rank e estar recuperados.",20,50)
    local rows=guildActions()
    guildIndex=math.max(1,math.min(guildIndex,#rows))
    local first=math.floor((guildIndex-1)/11)*11+1
    for i=first,math.min(first+10,#rows) do
        local row=rows[i]
        local y=90+(i-first)*42
        g.setColor(guildIndex==i and 0.28 or 0.15,0.23,0.34);g.rectangle("fill",20,y,650,36,4,4)
        g.setColor(1,1,1);g.print(row.label,30,y+8)
    end
    if current then
        g.setColor(0.9,0.94,1);g.print("Lider: "..current.leader,700,90)
        for i,member in ipairs(G.members(current,people())) do g.print(member.name.." | "..status(member),700,120+i*28) end
    end
    g.setColor(0.9,0.94,1);g.printf(message,20,620,g.getWidth()-40)
end
local function careerAction(i)
    local j=F.jobs[i]
    if j then local _,msg=F.apply(player,j.id);message=msg end
end
local function drawCareer(g)
    g.clear(0.07,0.09,0.13);g.setColor(0.9,0.94,1)
    g.print("VIDA PROFISSIONAL | Esc: voltar",20,20)
    g.print("Emprego: "..F.job(player.job).name.." | Experiencia profissional: "..player.careerXP,20,55)
    g.print("Creditos: "..player.money.." | Divida: "..player.debt.." | Despesa mensal: "..City.cost(cities,player),20,82)
    for i,j in ipairs(F.jobs) do
        local y=130+(i-1)*54
        g.setColor(careerIndex==i and 0.28 or 0.15,0.23,0.34);g.rectangle("fill",20,y,g.getWidth()-40,46,5,5)
        g.setColor(1,1,1);g.print(j.name.." | Salario: "..math.floor(j.salary*City.salaryFactor(cities,player)+0.5).." | "..(F.eligible(player,j) and "Disponivel" or "Bloqueado"),30,y+5)
        g.print("Experiencia: "..j.experience..(j.class and (" | Classe: "..j.class) or (j.awakened and " | Despertado" or "")),30,y+23)
    end
    g.setColor(0.9,0.94,1);g.printf(message,20,500,g.getWidth()-40)
    g.print("Enter ou clique para trocar de emprego. Trabalhar consome um mes.",20,550)
    g.setColor(0.17,0.23,0.34);g.rectangle("fill",20,600,160,38,5,5)
    g.setColor(1,1,1);g.print("Voltar",30,610)
end
local function cityRows()
    local rows={}
    for _,c in ipairs(cities.list) do
        local city=c
        rows[#rows+1]={label=city.name.." | Infraestrutura "..city.condition.."% | Rupturas "..city.ruptures..(player.cityId==city.id and " | Atual" or " | Viajar: 35 cr"),run=function()
            local ok,msg=City.travel(cities,player,city.id)
            if ok then P.act(player,"wait");tick() end
            return ok,msg
        end}
    end
    for _,h in ipairs(City.homes) do
        local home=h
        rows[#rows+1]={label="Comprar "..home.name.." | "..home.price.." cr",run=function() return City.buyHome(cities,player,home.id) end}
    end
    rows[#rows+1]={label="Vender imovel local",run=function() return City.sellHome(cities,player) end}
    for _,b in ipairs(City.businesses) do
        local business=b
        rows[#rows+1]={label="Abrir "..business.name.." | "..business.price.." cr",run=function() return City.found(cities,player,business.id) end}
    end
    rows[#rows+1]={label="Encerrar negocio local",run=function() return City.close(cities,player) end}
    rows[#rows+1]={label="Voltar",run=function() cityScreen=false;return true,"" end}
    return rows
end
local function cityAction(i)
    local row=cityRows()[i]
    if row then local _,msg=row.run();message=msg end
end
local function drawCity(g)
    g.clear(0.07,0.09,0.13);g.setColor(0.9,0.94,1)
    local city=City.find(cities,player.cityId)
    local home=City.home(player)
    g.print("CIDADES E PATRIMONIO | "..city.name.." | Creditos: "..player.money,20,20)
    g.print("Moradia: "..(home and home.name or "Aluguel").." | Despesas: "..City.cost(cities,player).." | Renda liquida dos bens: "..City.income(cities,player),20,50)
    for i,row in ipairs(cityRows()) do
        local y=86+(i-1)*43
        g.setColor(cityIndex==i and 0.28 or 0.15,0.23,0.34);g.rectangle("fill",20,y,g.getWidth()-40,37,4,4)
        g.setColor(1,1,1);g.print(row.label,30,y+8)
    end
    local event=cities.events[#cities.events]
    g.setColor(0.9,0.94,1);g.printf(event and ("Ultimo evento: "..event) or "Nenhuma ruptura registrada.",20,535,g.getWidth()-40)
    g.printf(message,20,570,g.getWidth()-40)
    g.print("Setas / Enter ou clique | Esc: voltar",20,630)
end
local function socialAction(index)
    local target=npcs[socialTarget]
    local action=S.actions[index]
    if not target or not action then return end
    local ok,msg=S.interact(player,target,action.id,world.month+1,love.math.random)
    if ok then P.act(player,"wait");tick() end
    message=msg
end
local function drawSocial(g)
    g.clear(0.07,0.09,0.13);g.setColor(0.9,0.94,1)
    g.print("VIDA SOCIAL | Esc: voltar | Setas esquerda/direita: pessoa",20,20)
    local page=math.floor((socialTarget-1)/4)*4
    for i=page+1,math.min(page+4,#npcs) do
        local npc=npcs[i]
        local x=20+(i-page-1)*205
        g.setColor(socialTarget==i and 0.28 or 0.15,0.23,0.34);g.rectangle("fill",x,60,190,36,4,4)
        g.setColor(1,1,1);g.print(npc.name,x+10,69)
    end
    local p=npcs[socialTarget]
    if not p then g.print("Nenhum adulto disponivel.",20,115);return end
    local r=S.relation(p,player)
    local t=S.relation(player,p)
    g.setColor(0.9,0.94,1)
    g.print(p.name.." | "..status(p).." | "..City.find(cities,p.cityId).name,20,115)
    g.print("Interesses: "..table.concat(p.interests,", "),20,142)
    g.print("Sociabilidade: "..p.personality.sociability.." | Empatia: "..p.personality.empathy.." | Ambicao: "..p.personality.ambition,20,170)
    g.print("Visao de voce: "..S.label(r).." | Afinidade "..r.affinity.." | Confianca "..r.trust.." | Rivalidade "..r.rivalry,20,198)
    g.print("Sua visao: "..S.label(t).." | Afinidade "..t.affinity.." | Interesses comuns: "..S.common(player,p),20,225)
    for i,action in ipairs(S.actions) do
        local y=265+(i-1)*41
        g.setColor(socialIndex==i and 0.28 or 0.15,0.23,0.34);g.rectangle("fill",20,y,470,35,4,4)
        g.setColor(1,1,1);g.print(action.name,30,y+8)
    end
    g.setColor(0.65,0.78,1);g.print("Relacoes do NPC",510,265)
    local n=0
    for _,other in ipairs(npcs) do
        if other~=p and n<3 then
            n=n+1;local link=S.relation(p,other)
            g.print(other.name..": "..S.label(link).." ("..link.affinity..")",510,265+n*25)
        end
    end
    g.print("Memorias sobre voce",510,365)
    for j=0,math.min(4,#r.memories-1) do
        local mem=r.memories[#r.memories-j]
        local label=mem.kind
        for _,a in ipairs(S.actions) do if a.id==mem.kind then label=a.name end end
        g.printf("Mes "..mem.month.." | "..label.." ("..mem.affinity..")",510,382+j*35,g.getWidth()-530)
    end
    g.setColor(0.9,0.94,1);g.printf(message,20,565,g.getWidth()-40)
    g.print("Cada interacao valida consome um mes. Interesses do jogador: "..table.concat(player.interests,", "),20,625)
    g.print("Cima/baixo e Enter ou clique para interagir.",20,655)
end
local function cycle(list,value)
    for i,v in ipairs(list) do if v==value then return list[i%#list+1] end end
    return list[1]
end
local function romanceRows()
    local rows={
        {name="Identidade: "..(player.gender or "Escolher"),run=function()
            player.gender=cycle(R.genders,player.gender);return false,"Identidade atualizada."
        end},
        {name="Preferencia romantica: "..(player.preference or "Escolher"),run=function()
            player.preference=cycle(R.preferences,player.preference);return false,"Preferencia atualizada."
        end}
    }
    for _,a in ipairs(R.actions) do
        local action=a
        rows[#rows+1]={name=action.name,run=function()
            return R.interact(player,npcs[romanceTarget],action.id,world.month+1,love.math.random)
        end}
    end
    rows[#rows+1]={name="Voltar",run=function() romanceScreen=false;return false,"" end}
    return rows
end
local function romanceAction(i)
    local row=romanceRows()[i]
    if row then local elapsed,msg=row.run();if elapsed then P.act(player,"wait");tick() end;message=msg end
end
local function partnerName(p)
    for _,other in ipairs(people()) do if p.partnerId==other.socialId then return other.name end end
    return "-"
end
local function drawRomance(g)
    g.clear(0.07,0.09,0.13);g.setColor(0.9,0.94,1)
    g.print("RELACIONAMENTOS | Esc: voltar | Setas esquerda/direita: pessoa",20,20)
    local page=math.floor((romanceTarget-1)/4)*4
    for i=page+1,math.min(page+4,#npcs) do
        local npc=npcs[i]
        local x=20+(i-page-1)*205
        g.setColor(romanceTarget==i and 0.28 or 0.15,0.23,0.34);g.rectangle("fill",x,60,190,36,4,4)
        g.setColor(1,1,1);g.print(npc.name,x+10,69)
    end
    local p=npcs[romanceTarget]
    if not p then g.print("Nenhum adulto disponivel.",20,115);return end
    local a,b=S.relation(player,p),S.relation(p,player)
    g.setColor(0.9,0.94,1)
    g.print("Voce: "..R.status(player).." | Parceiro: "..partnerName(player),20,112)
    g.print(p.name.." | "..p.age.." anos | "..p.gender.." | "..R.status(p).." | Parceiro: "..partnerName(p),20,140)
    g.print("Atracao sua: "..R.attraction(player,p).." | Atracao do NPC: "..R.attraction(p,player),20,168)
    g.print("Afinidade mutua: "..a.affinity.." / "..b.affinity.." | Confianca: "..a.trust.." / "..b.trust,20,195)
    for i,row in ipairs(romanceRows()) do
        local y=235+(i-1)*42
        g.setColor(romanceIndex==i and 0.28 or 0.15,0.23,0.34);g.rectangle("fill",20,y,560,36,4,4)
        g.setColor(1,1,1);g.print(row.name,30,y+8)
    end
    g.setColor(0.9,0.94,1);g.printf(message,20,590,g.getWidth()-40)
    g.print("Namoro e casamento exigem interesse reciproco. Recusas tambem consomem um mes.",20,645)
end
local function familyAction(i)
    if i==3 then familyScreen=false;return end
    local partner
    for _,p in ipairs(npcs) do if p.socialId==player.partnerId then partner=p end end
    local ok,msg=Family.plan(families,player,partner,i==1 and "birth" or "adoption",world.month+1,love.math.random)
    if ok then P.act(player,"wait");tick() end
    message=msg
end
local function drawFamily(g)
    g.clear(0.07,0.09,0.13);g.setColor(0.9,0.94,1)
    g.print("FAMILIA E GERACOES | Esc: voltar",20,20)
    g.print("Parceiro: "..partnerName(player).." | Dependentes: "..#player.childIds.." | Custo mensal: "..Family.cost(families,player),20,56)
    local labels={"Planejar nascimento (150 cr)","Planejar adocao (100 cr)","Voltar"}
    for i,label in ipairs(labels) do
        local y=95+(i-1)*42
        g.setColor(familyIndex==i and 0.28 or 0.15,0.23,0.34);g.rectangle("fill",20,y,450,36,4,4)
        g.setColor(1,1,1);g.print(label,30,y+8)
    end
    g.setColor(0.9,0.94,1);g.print("Arvore familiar",20,242)
    for i,id in ipairs(player.childIds) do
        local child=Family.find(families,people(),id)
        if child then
            g.print(child.name.." | "..child.age.." anos"..(child.dead and " (falecido)" or "").." | "..(child.origin=="adoption" and "Adotado" or "Biologico").." | Educacao: "..child.education.." meses",20,270+(i-1)*32)
        end
    end
    local pending=0
    for _,plan in ipairs(families.pending) do
        for _,id in ipairs(plan.parents) do if id==player.socialId then pending=math.max(0,plan.due-world.month) end end
    end
    g.print("Plano em andamento: "..(pending>0 and pending.." meses restantes" or "Nenhum"),20,390)
    g.print("Mundo: "..#npcs.." NPCs adultos | "..#families.minors.." menores",20,420)
    g.printf(familyEvent or "Nenhum evento familiar registrado.",20,460,g.getWidth()-40)
    g.printf(lifeEvent or ("Falecimentos registrados: "..#families.archive),20,490,g.getWidth()-40)
    g.printf(message,20,530,g.getWidth()-40)
    g.print("Criancas estudam dos 6 aos 17 anos e entram na simulacao adulta aos 18.",20,620)
end
local function inherit()
    if not succession or not succession.heir then return end
    local heir=succession.heir
    for i,p in ipairs(npcs) do if p==heir then table.remove(npcs,i);break end end
    player=heir;generation=generation+1;succession=nil
    battle=nil;shop=false;guildScreen=false;careerScreen=false;cityScreen=false;socialScreen=false;romanceScreen=false;familyScreen=false
    teamMode=false;socialTarget=1;romanceTarget=1;guildIndex=1
    message="Nova geracao: "..player.name..". Seus niveis e habilidades foram preservados."
end
local function drawSuccession(g)
    g.clear(0.07,0.09,0.13);g.setColor(0.9,0.94,1)
    g.print("FIM DE UMA VIDA | Geracao "..generation,30,35)
    g.print(succession.previous.." faleceu aos "..succession.age.." anos.",30,95)
    g.print("Causa: "..succession.cause,30,128)
    if succession.heir then
        local heir=succession.heir
        g.print("Sucessor: "..heir.name.." | "..heir.age.." anos | "..status(heir),30,200)
        g.print("A heranca nao transfere poderes, nivel ou rank.",30,235)
        g.setColor(0.17,0.23,0.34);g.rectangle("fill",30,300,440,45,6,6)
        g.setColor(1,1,1);g.print("Continuar como descendente (Enter)",45,313)
    else
        g.print("Nao ha descendente adulto vivo para continuar.",30,200)
        g.print("Fim desta linhagem jogavel.",30,235)
    end
end
local function drawSlots(g)
    g.clear(0.07,0.09,0.13);g.setColor(0.9,0.94,1)
    g.print("DESPERTAR INFINITO | Partidas",30,32)
    g.print("Escolha um espaco para iniciar ou continuar (1, 2, 3).",30,80)
    for i,row in ipairs(slotRows) do
        local y=135+(i-1)*95
        g.setColor(0.17,0.23,0.34);g.rectangle("fill",30,y,g.getWidth()-60,75,6,6)
        g.setColor(1,1,1);g.print("Partida "..i,45,y+12);g.print(row.label,45,y+40)
    end
    g.print("Cada partida possui duas copias alternadas de seguranca.",30,460)
end
local function drawGame()
    local g=love.graphics
    if slotMenu then drawSlots(g);return end
    if succession then drawSuccession(g);return end
    if battle then drawBattle(g);return end
    if shop then drawShop(g);return end
    if guildScreen then drawGuild(g);return end
    if careerScreen then drawCareer(g);return end
    if cityScreen then drawCity(g);return end
    if socialScreen then drawSocial(g);return end
    if romanceScreen then drawRomance(g);return end
    if familyScreen then drawFamily(g);return end
    g.clear(0.07,0.09,0.13);g.setColor(0.9,0.94,1)
    g.print("DESPERTAR INFINITO | Prototipo 0.13 | Geracao "..generation,20,18)
    g.print(string.format("%s | %d anos | %s",player.name,player.age,status(player)),20,52)
    g.print(string.format("Creditos: %d | XP: %d/%d",player.money,player.xp,player.awakened and P.required(player.level) or 0),20,78)
    g.print(string.format("Forca: %d | Mana: %d | Resistencia: %d",player.strength,player.mana,player.endurance),20,104)
    g.print(string.format("Classe: %s | Afinidade: %s | Talento: %s",player.class or "-",player.affinity or "-",player.talent or "-"),20,130)
    local skill=player.activeAbility and player.abilities[player.activeAbility]
    g.print(skill and string.format("Habilidade ativa: %s (Nv. %d)",player.activeAbility,skill.level) or "Habilidade ativa: nenhuma",20,156)
    local w=280
    for i,c in ipairs(choices) do
        local y=190+(i-1)*34
        g.setColor(0.17,0.23,0.34);g.rectangle("fill",20,y,w,30,5,5)
        g.setColor(1,1,1);g.print((i==10 and "0" or tostring(i))..". "..c[1],30,y+7)
    end
    g.setColor(0.65,0.78,1);g.print("Outros habitantes:",330,190)
    for i=1,math.min(3,#npcs) do
        local npc=npcs[i]
        g.print(npc.name.." | "..status(npc),330,190+i*42)
        g.print(npc.class or "Sem poderes",330,208+i*42)
    end
    g.setColor(0.17,0.23,0.34);g.rectangle("fill",330,365,270,36,5,5)
    g.setColor(1,1,1);g.print("F2. Cidades e patrimonio",340,375)
    g.print(City.find(cities,player.cityId).name,330,420)
    g.setColor(0.17,0.23,0.34);g.rectangle("fill",330,450,270,36,5,5)
    g.setColor(1,1,1);g.print("F3. Vida social",340,460)
    g.setColor(0.17,0.23,0.34);g.rectangle("fill",330,490,270,36,5,5)
    g.setColor(1,1,1);g.print("F4. Relacionamentos",340,500)
    g.setColor(0.17,0.23,0.34);g.rectangle("fill",625,490,300,36,5,5)
    g.setColor(1,1,1);g.print("F5. Familia e geracoes",635,500)
    g.setColor(0.65,0.78,1)
    g.print("Portais ativos | setas esquerda/direita",625,190)
    local d=world.open[selected]
    if d then
        g.setColor(0.9,0.94,1)
        g.print(string.format("%d/%d | #%d | Rank %s",selected,#world.open,d.id,d.rank),625,220)
        g.print(d.biome,625,248)
        g.printf(d.count.." x "..d.monster,625,276,320)
        g.printf("Chefe: "..d.boss,625,316,320)
        g.print("Prazo: "..(d.expires-world.month).." meses",625,356)
        g.print("Recompensa: "..d.reward.." creditos",625,384)
        local ok,reason=D.allowed(player,d)
        g.printf(ok and ("Estimativa de poder: "..D.chance(player,d).."/100") or reason,625,412,320)
        g.print("Cidade: "..(d.cityId and City.find(cities,d.cityId).name or "-"),625,460)
    else g.print("Nenhum portal aberto.",625,220) end
    g.setColor(0.9,0.94,1)
    g.print(string.format("Mes %d | Fechados: %d | Rupturas: %d",world.month,world.cleared,world.ruptures),20,536)
    g.print("Recuperacao: "..(player.recovery or 0).." meses | Emprego: "..F.job(player.job).name.." | Divida: "..player.debt,20,562)
    local items={}
    for name,count in pairs(player.inventory or {}) do items[#items+1]=name..": "..count end
    table.sort(items)
    g.printf("Inventario: "..(#items>0 and table.concat(items," | ") or "Vazio"),20,588,g.getWidth()-40)
    g.printf(message,20,630,g.getWidth()-40)
    g.print("Equipe: "..(teamMode and "Guilda" or "Solo").." | Cada acao mensal atualiza os NPCs.",20,680)
end
local function gameKey(key)
    if slotMenu then local i=tonumber(key);if i and i>=1 and i<=Save.slots then openSlot(i) end;return end
    if key=="f6" then openMenu();return end
    if key=="f9" then if persist() then message="Partida salva." end;return end
    if succession then if key=="return" or key=="kpenter" then inherit() end;return end
    if familyScreen then
        if key=="escape" then familyScreen=false
        elseif key=="up" then familyIndex=math.max(1,familyIndex-1)
        elseif key=="down" then familyIndex=math.min(3,familyIndex+1)
        elseif key=="return" or key=="kpenter" then familyAction(familyIndex) end
        return
    end
    if romanceScreen then
        if key=="escape" then romanceScreen=false
        elseif key=="left" then romanceTarget=math.max(1,romanceTarget-1)
        elseif key=="right" then romanceTarget=math.min(#npcs,romanceTarget+1)
        elseif key=="up" then romanceIndex=math.max(1,romanceIndex-1)
        elseif key=="down" then romanceIndex=math.min(#romanceRows(),romanceIndex+1)
        elseif key=="return" or key=="kpenter" then romanceAction(romanceIndex) end
        return
    end
    if socialScreen then
        if key=="escape" then socialScreen=false
        elseif key=="left" then socialTarget=math.max(1,socialTarget-1)
        elseif key=="right" then socialTarget=math.min(#npcs,socialTarget+1)
        elseif key=="up" then socialIndex=math.max(1,socialIndex-1)
        elseif key=="down" then socialIndex=math.min(#S.actions,socialIndex+1)
        elseif key=="return" or key=="kpenter" then socialAction(socialIndex) end
        return
    end
    if cityScreen then
        if key=="escape" then cityScreen=false
        elseif key=="up" then cityIndex=math.max(1,cityIndex-1)
        elseif key=="down" then cityIndex=math.min(#cityRows(),cityIndex+1)
        elseif key=="return" or key=="kpenter" then cityAction(cityIndex) end
        return
    end
    if careerScreen then
        if key=="escape" then careerScreen=false
        elseif key=="up" then careerIndex=math.max(1,careerIndex-1)
        elseif key=="down" then careerIndex=math.min(#F.jobs,careerIndex+1)
        elseif key=="return" or key=="kpenter" then careerAction(careerIndex) end
        return
    end
    if guildScreen then
        if key=="escape" then guildScreen=false
        elseif key=="up" then guildIndex=math.max(1,guildIndex-1)
        elseif key=="down" then guildIndex=math.min(#guildActions(),guildIndex+1)
        elseif key=="return" or key=="kpenter" then guildAction(guildIndex) end
        return
    end
    if shop then
        if key=="escape" then shop=false
        elseif key=="up" then shopIndex=math.max(1,shopIndex-1)
        elseif key=="down" then shopIndex=math.min(#E.catalog+2*#E.materials,shopIndex+1)
        elseif key=="return" or key=="kpenter" then shopAction() end
        return
    end
    if battle then local i=tonumber(key);if i and battleChoices[i] then combatAction(battleChoices[i][2]) end;return end
    if key=="f2" then advance("city");return end
    if key=="f3" then advance("social");return end
    if key=="f4" then advance("romance");return end
    if key=="f5" then advance("family");return end
    if key=="left" then selected=math.max(1,selected-1);return end
    if key=="right" then selected=math.max(1,math.min(#world.open,selected+1));return end
    local i=key=="0" and 10 or tonumber(key)
    if i and choices[i] then advance(choices[i][2]) end
end
local function gameMouse(x,y,button)
    if button~=1 then return end
    if slotMenu then
        if x>=30 and x<=love.graphics.getWidth()-30 then for i=1,Save.slots do local top=135+(i-1)*95;if y>=top and y<top+75 then openSlot(i);return end end end
        return
    end
    if succession then if x>=30 and x<=470 and y>=300 and y<=345 then inherit() end;return end
    if familyScreen then
        if x>=20 and x<=470 then for i=1,3 do local y0=95+(i-1)*42;if y>=y0 and y<y0+36 then familyIndex=i;familyAction(i);return end end end
        return
    end
    if romanceScreen then
        if y>=60 and y<96 then local page=math.floor((romanceTarget-1)/4)*4;for i=page+1,math.min(page+4,#npcs) do local left=20+(i-page-1)*205;if x>=left and x<left+190 then romanceTarget=i;return end end end
        if x>=20 and x<=580 then for i=1,#romanceRows() do local top=235+(i-1)*42;if y>=top and y<top+36 then romanceIndex=i;romanceAction(i);return end end end
        return
    end
    if socialScreen then
        if y>=60 and y<96 then local page=math.floor((socialTarget-1)/4)*4;for i=page+1,math.min(page+4,#npcs) do local left=20+(i-page-1)*205;if x>=left and x<left+190 then socialTarget=i;return end end end
        if x>=20 and x<=490 then for i=1,#S.actions do local top=265+(i-1)*41;if y>=top and y<top+35 then socialIndex=i;socialAction(i);return end end end
        return
    end
    if cityScreen then
        if x>=20 and x<=love.graphics.getWidth()-20 then
            for i=1,#cityRows() do local top=86+(i-1)*43;if y>=top and y<top+37 then cityIndex=i;cityAction(i);return end end
        end
        return
    end
    if careerScreen then
        if x>=20 and x<=love.graphics.getWidth()-20 then
            if x<=180 and y>=600 and y<638 then careerScreen=false;return end
            for i=1,#F.jobs do local top=130+(i-1)*54;if y>=top and y<top+46 then careerIndex=i;careerAction(i);return end end
        end
        return
    end
    if guildScreen then
        if x>=20 and x<=670 then local first=math.floor((guildIndex-1)/11)*11+1;for i=first,math.min(first+10,#guildActions()) do local y0=90+(i-first)*42;if y>=y0 and y<y0+36 then guildIndex=i;guildAction(i);return end end end
        return
    end
    if shop then
        if x>=20 and x<=love.graphics.getWidth()-20 then
            if y>=620 and y<655 and x<=180 then shop=false;return end
            for i=1,#E.catalog do local top=80+(i-1)*43;if y>=top and y<top+38 then shopIndex=i;shopAction();return end end
            for i=1,#E.materials do local top=350+(i-1)*39;if y>=top and y<top+34 then shopIndex=#E.catalog+i+(x>love.graphics.getWidth()/2 and #E.materials or 0);shopAction();return end end
        end
        return
    end
    if battle then
        if x>=20 and x<=370 then
            for i,c in ipairs(battleChoices) do local top=240+(i-1)*48;if y>=top and y<top+40 then combatAction(c[2]);return end end
        end
        return
    end
    if x>=330 and x<=600 and y>=365 and y<401 then advance("city");return end
    if x>=330 and x<=600 and y>=450 and y<486 then advance("social");return end
    if x>=330 and x<=600 and y>=490 and y<526 then advance("romance");return end
    if x>=625 and x<=925 and y>=490 and y<526 then advance("family");return end
    if x>=625 and y>=190 and y<248 and #world.open>0 then
        selected=selected%#world.open+1;return
    end
    if x<20 or x>300 then return end
    for i,c in ipairs(choices) do
        local top=190+(i-1)*34
        if y>=top and y<top+30 then advance(c[2]);return end
    end
end

function love.draw()
    drawGame()
    local g=love.graphics
    g.setColor(0.65,0.78,1)
    if not slotMenu then g.print("Partida "..slot.." | F6: menu | F9: salvar",g.getWidth()-340,18) end
    if saveError then
        g.setColor(0.50,0.14,0.14);g.rectangle("fill",0,g.getHeight()-42,g.getWidth(),42)
        g.setColor(1,1,1);g.printf("Falha no save: "..saveError,10,g.getHeight()-38,g.getWidth()-20)
    end
end
function love.keypressed(key)
    gameKey(key)
    if not slotMenu then persist() end
end
function love.mousepressed(x,y,button)
    gameMouse(x,y,button)
    if not slotMenu then persist() end
end
function love.quit()
    if not slotMenu and not persist() then return true end
end
