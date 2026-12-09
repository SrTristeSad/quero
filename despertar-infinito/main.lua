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
local Character=require("src.character")
local Dashboard=require("src.dashboard")
local Events=require("src.events")
local Population=require("src.population")
local Q=require("src.contracts")
local Rep=require("src.reputation")
local rankingScreen,rankingMode,rankingOffset=false,1,0
local contracts,contractScreen,contractIndex,contractOffset=nil,false,1,0
local narrative,eventError,eventChoice
local utf8=require("utf8")
local draft,draftSlot,draftError,draftFocus
local journal,journalScreen,journalOffset={},false,0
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
            Q.autoAccept(contracts,npc,world,love.math.random)
            local accepted=Q.active(contracts,npc)
            City.auto(cities,npc)
            if npc.awakened then E.auto(npc) end
            if not accepted or accepted.kind~="materials" then F.tradeNPC(market,npc) end
            if npc.awakened and npc.rank and not npc.guildId and love.math.random(1,100)<=25 then
                G.join(guilds,npc,love.math.random(1,2),people())
            end
            local portal=accepted and accepted.kind=="portal" and D.find(world,accepted.portalId) or D.choose(world,npc)
            local delivered=accepted and accepted.kind~="portal" and Q.deliver(contracts,npc,world,City.find(cities,npc.cityId))
            if delivered then P.act(npc,"wait")
            elseif portal and D.allowed(npc,portal) and love.math.random(1,100)<=50 then
                local allies=G.team(npc,npcs,function(a) return D.allowed(a,portal) end,used)
                local ok=D.raid(world,npc,portal.id,love.math.random,allies)
                if ok then
                    local owner,notice=Q.onClear(contracts,world,people(),portal.id)
                    if owner==player then Character.record(journal,world.month,player.name,"Contrato",notice) end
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
    for _,event in ipairs(events) do Character.record(journal,world.month,player.name,"Familia",event) end
    local deaths=Life.sweep(families,guilds,people(),world.month,love.math.random)
    for _,event in ipairs(deaths) do Character.record(journal,world.month,player.name,"Mundo",event) end
    for _,event in ipairs(world.history) do if event.status=="rupture" and event.closedMonth==world.month then Character.record(journal,world.month,player.name,"Mundo","Ruptura rank "..event.rank.." em "..City.find(cities,event.cityId).name) end end
    if #deaths>0 then lifeEvent=deaths[#deaths] end
    local socialId=npcs[socialTarget] and npcs[socialTarget].socialId
    local romanceId=npcs[romanceTarget] and npcs[romanceTarget].socialId
    for i=#npcs,1,-1 do if npcs[i].dead then table.remove(npcs,i) end end
    for i,p in ipairs(npcs) do if p.socialId==socialId then socialTarget=i end;if p.socialId==romanceId then romanceTarget=i end end
    Q.tick(contracts,world,people())
    Q.refresh(contracts,cities,world,love.math.random)
    local moved=Population.migrate(player,npcs,cities,love.math.random)
    for _,move in ipairs(moved) do
        if move.from==player.cityId or move.to==player.cityId then
            Character.record(journal,world.month,player.name,"Mundo",move.person.name.." mudou para "..City.find(cities,move.to).name..".")
        end
    end
    local arrivals=Population.fill(families,player,npcs,cities,love.math.random,false)
    if #arrivals>0 then Character.record(journal,world.month,player.name,"Mundo",#arrivals.." novos habitantes chegaram as cidades.") end
    socialTarget=math.max(1,math.min(socialTarget,#npcs))
    romanceTarget=math.max(1,math.min(romanceTarget,#npcs))
    if player.dead then
        succession={previous=player.name,age=player.age,cause=player.deathCause,heir=nil}
        local heir=Life.heir(player,npcs,{})
        if heir then succession.heir=heir end
    end
    selected=math.max(1,math.min(selected,#world.open))
    if not player.dead then
        Events.offer(narrative,player,npcs,City.find(cities,player.cityId),world,love.math.random)
        eventError=nil;eventChoice=1
    end
end
local function combatAction(action)
    local ok,msg=C.step(battle,action,love.math.random)
    if not ok then battle.log=msg;return end
    if battle.status~="active" then
        local _,result=D.finish(world,battle,love.math.random)
        message=result
        local owner,notice=Q.onClear(contracts,world,people(),battle.portalId)
        if owner==player then Character.record(journal,world.month,player.name,"Contrato",notice);message=message.." "..notice end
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
    if action=="ranking" then rankingScreen=true;rankingMode=1;rankingOffset=0;return
    elseif action=="contracts" then contractScreen=true;contractIndex=1;contractOffset=0;return
    elseif action=="journal" then journalScreen=true;journalOffset=0;return
    elseif action=="family" then familyScreen=true;familyIndex=1;return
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
    rankingScreen=false;rankingMode=1;rankingOffset=0
    contractScreen=false;contractIndex=1;contractOffset=0
    shop=false;guildScreen=false;careerScreen=false;cityScreen=false;socialScreen=false;romanceScreen=false;familyScreen=false;journalScreen=false;journalOffset=0
    shopIndex=1;guildIndex=1;careerIndex=1;cityIndex=1;socialTarget=1;socialIndex=1;romanceTarget=1;romanceIndex=1;familyIndex=1
end
local function newGame(profile)
    resetScreens();succession=nil;battle=nil;lifeEvent=nil;familyEvent=nil;generation=1;teamMode=false
    narrative=Events.new();eventError=nil;eventChoice=1
    player=P.new(profile.name,{civilian=true})
    R.init(player,profile.gender,profile.preference)
    player.cityId=profile.cityId
    npcs={P.new("Lia",{civilian=true}),P.new("Caio",{civilian=true}),P.new("Nina",{civilian=true})}
    P.awaken(npcs[2],love.math.random)
    guilds=G.new()
    market=F.new()
    cities=City.new()
    for i,person in ipairs(people()) do F.init(person);City.init(person);S.init(person,i,love.math.random);Family.init(person) end
    player.interests=profile.interests
    families=Family.new(#npcs+2)
    npcs[2].cityId=2;npcs[3].cityId=3
    R.init(npcs[1],"Feminino","Todos")
    R.init(npcs[2],"Masculino",R.preferences[love.math.random(1,4)])
    R.init(npcs[3],"Feminino",R.preferences[love.math.random(1,4)])
    Population.fill(families,player,npcs,cities,love.math.random,true)
    world=D.new(love.math.random)
    world.cityIds={1,2,3}
    world.mortality=true
    D.spawn(world,love.math.random,1).cityId=player.cityId
    D.spawn(world,love.math.random,2)
    contracts=Q.new();Q.refresh(contracts,cities,world,love.math.random)
    selected=1
    message="Sua vida comeca antes do despertar."
    journal={};Character.record(journal,0,player.name,"Vida","Inicio da vida adulta em "..City.find(cities,player.cityId).name..".")
end
local function snapshot()
    return {version=Save.version,player=player,npcs=npcs,world=world,market=market,cities=cities,guilds=guilds,families=families,
        generation=generation,succession=succession,battle=battle,teamMode=teamMode,selected=selected,lifeEvent=lifeEvent,
        familyEvent=familyEvent,message=message,journal=journal,narrative=narrative,contracts=contracts,rng=love.math.getRandomState()}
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
        journal=state.journal or {}
        narrative=state.narrative or Events.new();eventError=nil;eventChoice=1
        contracts=state.contracts or Q.new()
        if not state.contracts then Q.refresh(contracts,cities,world,love.math.random) end
    elseif reason=="Vazio" then
        draft=Character.draft();draftSlot=i;draftError=nil;draftFocus=1
        love.keyboard.setTextInput(true);return
    else saveError=reason;return end
    slot=i;slotMenu=false;saveError=nil;persist()
end
local function startDraft()
    local profile,err=Character.validate(draft,S.interests)
    if not profile then draftError=err;return end
    local existing,reason=Save.load(love.filesystem,draftSlot)
    if existing or reason~="Vazio" then draftError="Este espaco nao esta mais vazio.";return end
    newGame(profile);slot=draftSlot;slotMenu=false;draft=nil;draftSlot=nil;draftError=nil;saveError=nil
    love.keyboard.setTextInput(false);persist()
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
        rows[#rows+1]={label=city.name.." | Infraestrutura "..city.condition.."% | Adultos "..Population.count(player,npcs,city.id).." | Rupturas "..city.ruptures..(player.cityId==city.id and " | Atual" or " | Viajar: 35 cr"),run=function()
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
    g.setColor(0.17,0.23,0.34);g.rectangle("fill",850,60,40,36,4,4);g.rectangle("fill",900,60,40,36,4,4)
    g.setColor(1,1,1);g.print("<",864,69);g.print(">",914,69)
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
    g.setColor(0.17,0.23,0.34);g.rectangle("fill",850,60,40,36,4,4);g.rectangle("fill",900,60,40,36,4,4)
    g.setColor(1,1,1);g.print("<",864,69);g.print(">",914,69)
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
    contractScreen=false;rankingScreen=false
    narrative.pending=nil;eventError=nil;eventChoice=1
    battle=nil;shop=false;guildScreen=false;careerScreen=false;cityScreen=false;socialScreen=false;romanceScreen=false;familyScreen=false
    teamMode=false;socialTarget=1;romanceTarget=1;guildIndex=1;journalScreen=false;journalOffset=0
    message="Nova geracao: "..player.name..". Seus niveis e habilidades foram preservados."
    Character.record(journal,world.month,player.name,"Vida",message)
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
local function drawDraft(g)
    g.clear(0.07,0.09,0.13);g.setColor(0.9,0.94,1)
    g.print("NOVA VIDA | Crie seu personagem",30,30)
    g.print("Comece aos 18 anos, como civil. Seus poderes serao descobertos no jogo.",30,65)
    local cityNames={"Nova Aurora","Porto Arcano","Vale Cinzento"}
    local rows={"Nome: "..draft.name..(draftFocus==1 and "|" or ""),"Identidade: "..draft.gender,
        "Preferencia romantica: "..draft.preference,"Cidade inicial: "..cityNames[draft.cityId],
        "Interesse 1: "..S.interests[draft.interest1],"Interesse 2: "..S.interests[draft.interest2],"Iniciar vida","Cancelar"}
    for i,label in ipairs(rows) do
        local y=110+(i-1)*48
        g.setColor(draftFocus==i and 0.24 or 0.14,0.22,0.34);g.rectangle("fill",30,y,math.min(700,g.getWidth()-60),42,5,5)
        g.setColor(1,1,1);g.print(label,44,y+11)
    end
    g.setColor(0.9,0.94,1);g.print("Digite o nome. Setas selecionam e alteram; Enter confirma.",30,520)
    if draftError then g.setColor(1,0.55,0.5);g.printf(draftError,30,555,g.getWidth()-60) end
end
local function draftChange(delta)
    if draftFocus==2 then draft.gender=Character.cycle(Character.genders,draft.gender,delta)
    elseif draftFocus==3 then draft.preference=Character.cycle(Character.preferences,draft.preference,delta)
    elseif draftFocus==4 then draft.cityId=(draft.cityId-1+delta)%3+1
    elseif draftFocus==5 or draftFocus==6 then
        local key=draftFocus==5 and "interest1" or "interest2"
        local other=draftFocus==5 and draft.interest2 or draft.interest1
        repeat draft[key]=(draft[key]-1+delta)%#S.interests+1 until draft[key]~=other
    end
end
local function cancelDraft()
    draft=nil;draftSlot=nil;draftError=nil;love.keyboard.setTextInput(false)
end
local function drawJournal(g)
    g.clear(0.07,0.09,0.13);g.setColor(0.9,0.94,1)
    g.print("DIARIO DE VIDA | "..#journal.." registros | Esc: voltar",24,25)
    g.print("Setas cima/baixo para navegar. Historico mais recente primeiro.",24,57)
    for i=1,8 do
        local e=journal[#journal-journalOffset-i+1]
        if e then
            local y=90+(i-1)*69
            g.setColor(0.12,0.17,0.25);g.rectangle("fill",24,y,g.getWidth()-48,62,5,5)
            g.setColor(0.65,0.78,1);g.print("Mes "..e.month.." | "..e.name.." | "..e.kind,36,y+5)
            g.setColor(0.9,0.94,1);g.printf(e.text,36,y+26,g.getWidth()-72)
        end
    end
end
local function panel(g,p)
    g.setColor(0.12,0.16,0.23);g.rectangle("fill",p.x,p.y,p.w,p.h,8,8)
end
local function drawDashboard(g)
    local l=Dashboard.layout(g.getWidth())
    g.clear(0.07,0.09,0.13)
    g.setColor(0.64,0.78,1);g.print("DESPERTAR INFINITO  /  Geracao "..generation.."  /  0.18",20,18)
    g.setColor(0.94,0.96,1);g.print(player.name.."  |  "..player.age.." anos  |  "..status(player),20,54)
    local city=City.find(cities,player.cityId)
    g.print(city.name.."  |  Mes "..world.month.."  |  "..R.status(player),20,82)
    g.print("Creditos "..player.money.."  |  Divida "..player.debt.."  |  "..F.job(player.job).name,20,110)
    local rep=Rep.init(player)
    g.print("Prestigio: "..Rep.label(player).." | Fama "..rep.fame.." | Confianca "..rep.trust,20,132)
    panel(g,l.left);panel(g,l.center);panel(g,l.right)
    g.setColor(0.65,0.78,1);g.print("ATIVIDADES",l.left.x+12,163)
    for _,b in ipairs(l.buttons) do
        g.setColor(b.action.id=="wait" and 0.24 or 0.17,0.25,0.36);g.rectangle("fill",b.x,b.y,b.w,b.h,4,4)
        g.setColor(1,1,1);g.print(b.action.key.."  "..b.action.label,b.x+8,b.y+4)
    end
    local x,w=l.center.x+12,l.center.w-24
    g.setColor(0.65,0.78,1);g.print("SUA HISTORIA",x,165)
    g.setColor(0.93,0.95,1)
    g.printf(message or "",x,195,w)
    local skill=player.activeAbility and player.abilities[player.activeAbility]
    g.setColor(0.65,0.78,1);g.print("PERFIL",x,265)
    g.setColor(0.93,0.95,1)
    g.printf("Classe: "..(player.class or "Civil").." | Afinidade: "..(player.affinity or "-").." | Talento: "..(player.talent or "-"),x,290,w)
    g.printf("FOR "..player.strength.."   MANA "..player.mana.."   RES "..player.endurance,x,342,w)
    g.printf("XP: "..player.xp.."/"..(player.awakened and P.required(player.level) or 0).." | "..(skill and player.activeAbility.." Nv. "..skill.level or "Sem habilidade"),x,369,w)
    g.setColor(0.65,0.78,1);g.print("ULTIMOS REGISTROS",x,413)
    for i=1,3 do
        local e=journal[#journal-i+1]
        if e then
            g.setColor(0.54,0.69,0.91);g.print("Mes "..e.month.." | "..e.kind,x,438+(i-1)*60)
            g.setColor(0.93,0.95,1);g.printf(e.text,x,459+(i-1)*60,w)
        end
    end
    local rx=l.right.x+12
    g.setColor(0.65,0.78,1);g.print("PORTAIS",rx,165)
    g.setColor(0.93,0.95,1)
    local d=world.open[selected]
    if d then
        g.print("#"..d.id.."  | Rank "..d.rank.."  | "..selected.."/"..#world.open,rx,195)
        g.printf(d.biome,rx,222,276)
        g.printf("Cidade: "..City.find(cities,d.cityId).name,rx,250,276)
        g.printf("Chefe: "..d.boss,rx,278,276)
        g.print("Prazo: "..(d.expires-world.month).." meses",rx,309)
        g.print("Recompensa: "..d.reward.." cr",rx,334)
        local ok,reason=D.allowed(player,d)
        g.printf(ok and "Entrada autorizada" or reason,rx,359,276)
    else g.print("Nenhum portal ativo.",rx,195) end
    for i,b in ipairs({l.previous,l.next}) do g.setColor(0.17,0.25,0.36);g.rectangle("fill",b.x,b.y,b.w,b.h,4,4);g.setColor(1,1,1);g.print(i==1 and "< Anterior" or "Proximo >",b.x+10,b.y+7) end
    g.setColor(0.65,0.78,1);g.print("MUNDO",rx,445)
    g.setColor(0.93,0.95,1)
    g.print("Adultos: "..(#npcs+1).." | Menores: "..#families.minors,rx,470)
    g.print("Fechados: "..world.cleared.." | Rupturas: "..world.ruptures,rx,496)
    g.print("Infraestrutura local: "..city.condition.."%",rx,522)
    g.print("Recuperacao: "..(player.recovery or 0).." meses",rx,548)
    g.print("Expedicao: "..(teamMode and "Equipe" or "Solo"),rx,574)
    g.print("Adultos locais: "..Population.count(player,npcs,player.cityId),rx,600)
    local items={}
    for name,count in pairs(player.inventory or {}) do if count>0 then items[#items+1]=name..": "..count end end
    table.sort(items)
    g.setColor(0.72,0.8,0.92);g.printf("Inventario: "..(#items>0 and table.concat(items," | ") or "Vazio"),20,660,g.getWidth()-40)
end
local function eventAction(i)
    local ok,msg=Events.resolve(narrative,player,npcs,City.find(cities,player.cityId),i,love.math.random)
    if ok then
        message=msg;eventError=nil
        Character.record(journal,world.month,player.name,"Evento",msg)
    else eventError=msg end
end
local function drawEvent(g)
    local e=narrative.pending
    g.clear(0.07,0.09,0.13)
    g.setColor(0.65,0.78,1);g.print("ACONTECIMENTO | Mes "..e.month,30,32)
    g.setColor(0.94,0.96,1);g.print(e.title,30,90)
    g.printf(e.body,30,135,g.getWidth()-60)
    for i,choice in ipairs(e.choices) do
        local y=245+(i-1)*82
        g.setColor(eventChoice==i and 0.24 or 0.14,0.24,0.36);g.rectangle("fill",30,y,g.getWidth()-60,68,6,6)
        g.setColor(1,1,1);g.printf(i..". "..choice.label,46,y+12,g.getWidth()-92)
    end
    g.setColor(0.65,0.78,1);g.print("Escolha uma resposta. Nenhum mes adicional sera consumido.",30,535)
    g.print("Setas / Enter, teclas numericas ou clique.",30,565)
    if eventError then g.setColor(1,0.55,0.5);g.printf(eventError,30,600,g.getWidth()-60) end
end
local function contractRows()
    local rows={}
    local active=Q.active(contracts,player)
    if active then
        rows[#rows+1]={label="Executar / entregar contrato ativo",run=function()
            local ok,msg=Q.deliver(contracts,player,world,City.find(cities,player.cityId))
            if ok then P.act(player,"wait");tick() end
            return ok,msg
        end}
        rows[#rows+1]={label="Abandonar contrato ativo",run=function() return Q.abandon(contracts,player,world) end}
    end
    for _,c in ipairs(contracts.list) do
        if c.cityId==player.cityId and c.status=="open" then
            local item=c
            rows[#rows+1]={label=item.title.." | +"..item.reward.." cr | Prazo: mes "..item.expires,
                detail=item.issuer..(item.material and (" | "..item.count.." x "..item.material) or (item.rank and (" | Rank "..item.rank) or "")),
                run=function() return Q.accept(contracts,player,item,world) end}
        end
    end
    rows[#rows+1]={label="Voltar",run=function() contractScreen=false;return true,"" end}
    return rows
end
local function contractAction(i)
    local row=contractRows()[i]
    if row then local _,msg=row.run();message=msg;contractIndex=math.max(1,math.min(contractIndex,#contractRows())) end
end
local function drawContracts(g)
    g.clear(0.07,0.09,0.13);g.setColor(0.9,0.94,1)
    g.print("CONTRATOS | "..City.find(cities,player.cityId).name.." | Esc: voltar",24,25)
    g.print("Concluidos no mundo: "..contracts.completed.." | Encerrados sem sucesso: "..contracts.failed,24,60)
    local active=Q.active(contracts,player)
    g.printf(active and ("Ativo: "..active.title.." | Prazo: mes "..active.expires.." | Recompensa: "..active.reward.." cr") or "Nenhum contrato ativo.",24,95,g.getWidth()-48)
    if active and active.kind=="portal" then g.print("Feche o portal indicado pela tela de expedicoes.",24,125) end
    local rows=contractRows()
    contractIndex=math.max(1,math.min(contractIndex,#rows))
    local first=math.floor((contractIndex-1)/7)*7+1
    for i=first,math.min(first+6,#rows) do
        local row=rows[i];local y=160+(i-first)*56
        g.setColor(contractIndex==i and 0.24 or 0.14,0.24,0.36);g.rectangle("fill",24,y,g.getWidth()-48,50,5,5)
        g.setColor(1,1,1);g.print(row.label,36,y+5)
        if row.detail then g.setColor(0.65,0.78,1);g.print(row.detail,36,y+27) end
    end
    g.setColor(0.9,0.94,1);g.printf(message or "",24,575,g.getWidth()-48)
    g.print("Setas / Enter ou clique. Servicos e entregas consomem um mes.",24,645)
end
local function rankingRows()
    if rankingMode==3 then return Rep.guilds(world,guilds,people()) end
    return Rep.hunters(people(),rankingMode==2 and "power" or "fame")
end
local function drawRanking(g)
    g.clear(0.07,0.09,0.13)
    g.setColor(0.9,0.94,1);g.print("REGISTRO MUNDIAL | Esc: voltar",24,25)
    local rep=Rep.init(player)
    g.print("Sua fama: "..rep.fame.." | Confianca publica: "..rep.trust.." | Reputacao local: "..(rep.localScores[player.cityId] or 0),24,60)
    for i,label in ipairs({"Fama dos cacadores","Poder base dos cacadores","Prestigio das guildas"}) do
        local x=24+(i-1)*300
        g.setColor(rankingMode==i and 0.26 or 0.15,0.24,0.36);g.rectangle("fill",x,95,288,40,5,5)
        g.setColor(1,1,1);g.print(label,x+12,107)
    end
    local rows=rankingRows()
    rankingOffset=math.max(0,math.min(rankingOffset,math.max(0,#rows-10)))
    for i=1,10 do
        local index=rankingOffset+i
        local item=rows[index]
        if item then
            local y=155+(i-1)*43
            g.setColor(rankingMode~=3 and item.id==player.socialId and 0.23 or 0.13,0.20,0.29)
            g.rectangle("fill",24,y,g.getWidth()-48,38,4,4)
            g.setColor(0.94,0.96,1);g.print("#"..index.."  "..item.name,36,y+10)
            local detail=rankingMode==3 and ("Membros "..item.members.." | Portais "..item.clears.." | Pontos "..item.score)
                or ("Rank "..item.rank.." | Nv "..item.level.." | Portais "..item.clears.." | "..(rankingMode==2 and "Poder " or "Fama ")..item.score)
            g.printf(detail,420,y+10,g.getWidth()-460,"right")
        end
    end
    g.setColor(0.65,0.78,1);g.print("Esquerda/direita: categoria | Cima/baixo ou roda: navegar",24,620)
end
local function drawGame()
    local g=love.graphics
    if draft then drawDraft(g);return end
    if slotMenu then drawSlots(g);return end
    if succession then drawSuccession(g);return end
    if battle then drawBattle(g);return end
    if narrative and narrative.pending then drawEvent(g);return end
    if shop then drawShop(g);return end
    if guildScreen then drawGuild(g);return end
    if careerScreen then drawCareer(g);return end
    if cityScreen then drawCity(g);return end
    if socialScreen then drawSocial(g);return end
    if romanceScreen then drawRomance(g);return end
    if familyScreen then drawFamily(g);return end
    if journalScreen then drawJournal(g);return end
    if contractScreen then drawContracts(g);return end
    if rankingScreen then drawRanking(g);return end
    drawDashboard(g)
end
local function gameKey(key)
    if draft then
        if key=="escape" then cancelDraft()
        elseif key=="up" then draftFocus=math.max(1,draftFocus-1)
        elseif key=="down" or key=="tab" then draftFocus=math.min(8,draftFocus+1)
        elseif key=="left" then draftChange(-1)
        elseif key=="right" then draftChange(1)
        elseif key=="backspace" and draftFocus==1 then local pos=utf8.offset(draft.name,-1);if pos then draft.name=draft.name:sub(1,pos-1) end
        elseif key=="return" or key=="kpenter" then
            if draftFocus==7 then startDraft() elseif draftFocus==8 then cancelDraft() elseif draftFocus==1 then draftFocus=2 else draftChange(1) end
        end
        return
    end
    if slotMenu then local i=tonumber(key);if i and i>=1 and i<=Save.slots then openSlot(i) end;return end
    if key=="f6" then openMenu();return end
    if key=="f9" then if persist() then message="Partida salva." end;return end
    if narrative and narrative.pending and not succession and not battle then
        local count=#narrative.pending.choices
        if key=="up" then eventChoice=math.max(1,eventChoice-1)
        elseif key=="down" then eventChoice=math.min(count,eventChoice+1)
        elseif key=="return" or key=="kpenter" then eventAction(eventChoice)
        else local i=tonumber(key);if i and i>=1 and i<=count then eventAction(i) end end
        return
    end
    if rankingScreen then
        if key=="escape" or key=="f10" then rankingScreen=false
        elseif key=="left" then rankingMode=(rankingMode+1)%3+1;rankingOffset=0
        elseif key=="right" then rankingMode=rankingMode%3+1;rankingOffset=0
        elseif key=="up" then rankingOffset=math.max(0,rankingOffset-1)
        elseif key=="down" then rankingOffset=math.min(math.max(0,#rankingRows()-10),rankingOffset+1) end
        return
    end
    if contractScreen then
        if key=="escape" then contractScreen=false
        elseif key=="up" then contractIndex=math.max(1,contractIndex-1)
        elseif key=="down" then contractIndex=math.min(#contractRows(),contractIndex+1)
        elseif key=="return" or key=="kpenter" then contractAction(contractIndex) end
        return
    end
    if journalScreen then
        if key=="escape" or key=="f7" then journalScreen=false
        elseif key=="up" then journalOffset=math.min(math.max(0,#journal-8),journalOffset+1)
        elseif key=="down" then journalOffset=math.max(0,journalOffset-1) end
        return
    end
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
    if key=="f7" then advance("journal");return end
    if key=="f8" then advance("contracts");return end
    if key=="f10" then advance("ranking");return end
    if key=="left" then selected=math.max(1,selected-1);return end
    if key=="right" then selected=math.max(1,math.min(#world.open,selected+1));return end
    local i=key=="0" and 10 or tonumber(key)
    if i and choices[i] then advance(choices[i][2]) end
end
local function gameMouse(x,y,button)
    if button~=1 then return end
    if draft then
        if x>=30 and x<=math.min(730,love.graphics.getWidth()-30) then
            for i=1,8 do local top=110+(i-1)*48;if y>=top and y<top+42 then draftFocus=i;if i==7 then startDraft() elseif i==8 then cancelDraft() elseif i>1 then draftChange(1) end;return end end
        end
        return
    end
    if slotMenu then
        if x>=30 and x<=love.graphics.getWidth()-30 then for i=1,Save.slots do local top=135+(i-1)*95;if y>=top and y<top+75 then openSlot(i);return end end end
        return
    end
    if narrative and narrative.pending and not succession and not battle then
        if x>=30 and x<=love.graphics.getWidth()-30 then
            for i=1,#narrative.pending.choices do local top=245+(i-1)*82;if y>=top and y<top+68 then eventChoice=i;eventAction(i);return end end
        end
        return
    end
    if rankingScreen then
        if y>=95 and y<135 then for i=1,3 do local left=24+(i-1)*300;if x>=left and x<left+288 then rankingMode=i;rankingOffset=0;return end end end
        return
    end
    if contractScreen then
        if x>=24 and x<=love.graphics.getWidth()-24 then local first=math.floor((contractIndex-1)/7)*7+1;for i=first,math.min(first+6,#contractRows()) do local top=160+(i-first)*56;if y>=top and y<top+50 then contractIndex=i;contractAction(i);return end end end
        return
    end
    if journalScreen then return end
    if succession then if x>=30 and x<=470 and y>=300 and y<=345 then inherit() end;return end
    if familyScreen then
        if x>=20 and x<=470 then for i=1,3 do local y0=95+(i-1)*42;if y>=y0 and y<y0+36 then familyIndex=i;familyAction(i);return end end end
        return
    end
    if romanceScreen then
        if y>=60 and y<96 then
            local page=math.floor((romanceTarget-1)/4)*4
            if x>=850 and x<890 then romanceTarget=math.max(1,page-3);return end
            if x>=900 and x<940 then romanceTarget=math.min(#npcs,page+5);return end
            for i=page+1,math.min(page+4,#npcs) do local left=20+(i-page-1)*205;if x>=left and x<left+190 then romanceTarget=i;return end end end
        if x>=20 and x<=580 then for i=1,#romanceRows() do local top=235+(i-1)*42;if y>=top and y<top+36 then romanceIndex=i;romanceAction(i);return end end end
        return
    end
    if socialScreen then
        if y>=60 and y<96 then
            local page=math.floor((socialTarget-1)/4)*4
            if x>=850 and x<890 then socialTarget=math.max(1,page-3);return end
            if x>=900 and x<940 then socialTarget=math.min(#npcs,page+5);return end
            for i=page+1,math.min(page+4,#npcs) do local left=20+(i-page-1)*205;if x>=left and x<left+190 then socialTarget=i;return end end end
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
    local layout=Dashboard.layout(love.graphics.getWidth())
    for _,b in ipairs(layout.buttons) do if Dashboard.inside(b,x,y) then advance(b.action.id);return end end
    if Dashboard.inside(layout.previous,x,y) then selected=math.max(1,selected-1)
    elseif Dashboard.inside(layout.next,x,y) then selected=math.max(1,math.min(#world.open,selected+1)) end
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
local function handleInput(fn,...)
    local beforeMonth=not slotMenu and world.month or nil
    local beforeMessage=message
    local beforeEvent=narrative and narrative.pending
    fn(...)
    if not slotMenu then
        if not beforeEvent and beforeMonth~=nil and (world.month~=beforeMonth or message~=beforeMessage) and message and message~="Partida salva." then
            Character.record(journal,world.month,player.name,"Vida",message)
        end
        persist()
    end
end
function love.keypressed(key) handleInput(gameKey,key) end
function love.mousepressed(x,y,button) handleInput(gameMouse,x,y,button) end
function love.textinput(t)
    if draft and draftFocus==1 and not t:match("[%c]") and #draft.name+#t<=72 then draft.name=draft.name..t end
end
function love.wheelmoved(x,y)
    if rankingScreen then rankingOffset=math.max(0,math.min(math.max(0,#rankingRows()-10),rankingOffset-math.floor(y)));return end
    if journalScreen then journalOffset=math.max(0,math.min(math.max(0,#journal-8),journalOffset+math.floor(y))) end
end
function love.quit()
    if not slotMenu and not persist() then return true end
end
