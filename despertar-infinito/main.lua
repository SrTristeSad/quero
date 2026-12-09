local P=require("src.progression")
local A=require("src.awakening")
local player,npcs,message
local choices={
    {"Tentar despertar","awaken"},{"Treinar","train"},{"Trabalhar","work"},
    {"Expedicao simulada","raid"},{"Reavaliar rank","evaluate"},
    {"Aprender habilidade","learn"},{"Avancar um mes","wait"}
}
local function tick()
    for _,npc in ipairs(npcs) do
        if not npc.awakened and love.math.random(1,100)<=15 then P.awaken(npc,love.math.random) end
        local acts=npc.awakened and {"train","work","raid"} or {"work","wait"}
        P.act(npc,acts[love.math.random(1,#acts)])
        if npc.awakened and npc.months%6==0 then P.evaluate(npc) end
    end
end
local function advance(action)
    if action=="evaluate" then
        local rank=P.evaluate(player)
        message=rank and ("Rank oficial: "..rank) or "Voce ainda nao despertou."
        return
    elseif action=="awaken" then
        if player.awakened then message="Voce ja despertou."; return end
        if love.math.random(1,100)<=35 then
            local _,msg=P.awaken(player,love.math.random);message=msg
        else message="O despertar nao aconteceu neste mes." end
        P.act(player,"wait")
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
    else
        if not P.act(player,action) then message="Atividade indisponivel antes do despertar.";return end
        message="Um mes passou. O mundo tambem evoluiu."
    end
    tick()
end
function love.load()
    love.window.setMode(820,660,{resizable=true,minwidth=700,minheight=640})
    love.window.setTitle("Despertar Infinito")
    player=P.new("Jogador",{civilian=true})
    npcs={P.new("Lia",{civilian=true}),P.new("Caio",{civilian=true}),P.new("Nina",{civilian=true})}
    P.awaken(npcs[2],love.math.random)
    message="Sua vida comeca antes do despertar."
    love.graphics.setFont(love.graphics.newFont(16))
end
local function status(p)
    return p.awakened and string.format("Nivel %d | Rank %s",p.level,p.rank or "Nao avaliado") or "Civil"
end
function love.draw()
    local g=love.graphics
    g.clear(0.07,0.09,0.13);g.setColor(0.9,0.94,1)
    g.print("DESPERTAR INFINITO | Prototipo 0.2",20,18)
    g.print(string.format("%s | %d anos | %s",player.name,player.age,status(player)),20,52)
    g.print(string.format("Creditos: %d | XP: %d/%d",player.money,player.xp,player.awakened and P.required(player.level) or 0),20,78)
    g.print(string.format("Forca: %d | Mana: %d | Resistencia: %d",player.strength,player.mana,player.endurance),20,104)
    g.print(string.format("Classe: %s | Afinidade: %s | Talento: %s",player.class or "-",player.affinity or "-",player.talent or "-"),20,130)
    local skill=player.activeAbility and player.abilities[player.activeAbility]
    g.print(skill and string.format("Habilidade ativa: %s (Nv. %d)",player.activeAbility,skill.level) or "Habilidade ativa: nenhuma",20,156)
    local w=280
    for i,c in ipairs(choices) do
        local y=190+(i-1)*42
        g.setColor(0.17,0.23,0.34);g.rectangle("fill",20,y,w,34,5,5)
        g.setColor(1,1,1);g.print(i..". "..c[1],30,y+7)
    end
    g.setColor(0.65,0.78,1);g.print("Outros habitantes:",330,190)
    for i,npc in ipairs(npcs) do
        g.print(npc.name.." | "..status(npc),330,190+i*42)
        g.print(npc.class or "Sem poderes",330,208+i*42)
    end
    g.setColor(0.9,0.94,1);g.printf(message,20,510,g.getWidth()-40)
    g.print("Cada acao mensal tambem atualiza os NPCs.",20,570)
end
function love.keypressed(key)
    local i=tonumber(key)
    if i and choices[i] then advance(choices[i][2]) end
end
function love.mousepressed(x,y,button)
    if button~=1 or x<20 or x>300 then return end
    for i,c in ipairs(choices) do
        local top=190+(i-1)*42
        if y>=top and y<top+34 then advance(c[2]);return end
    end
end
