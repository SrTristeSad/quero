local P = require("src.progression")
local player, npcs, message
local choices = {
    {"Treinar", "train"}, {"Trabalhar", "work"},
    {"Expedicao simulada", "raid"}, {"Reavaliar rank", "evaluate"},
    {"Avancar um mes", "wait"}
}
local function advance(action)
    if action=="evaluate" then
        message="Rank oficial: "..P.evaluate(player)
        return
    end
    if action=="wait" then
        player.months=player.months+1
        player.age=18+math.floor(player.months/12)
    else
        P.act(player,action)
    end
    for _,npc in ipairs(npcs) do
        local acts={"train","work","raid"}
        P.act(npc,acts[love.math.random(1,#acts)])
        if npc.months%6==0 then P.evaluate(npc) end
    end
    message="Um mes passou. O mundo tambem evoluiu."
end
function love.load()
    love.window.setMode(760,540,{resizable=true,minwidth=560,minheight=480})
    love.window.setTitle("Despertar Infinito")
    player=P.new("Jogador")
    npcs={P.new("Lia"),P.new("Caio"),P.new("Nina")}
    message="Sua vida como despertado comeca."
    love.graphics.setFont(love.graphics.newFont(16))
end
function love.draw()
    local g=love.graphics
    g.clear(0.07,0.09,0.13)
    g.setColor(0.9,0.94,1)
    g.print("DESPERTAR INFINITO | Prototipo 0.1",20,18)
    g.print(string.format("%s | %d anos | Nivel %d | Rank %s",player.name,player.age,player.level,player.rank),20,54)
    g.print(string.format("XP: %d/%d | Creditos: %d",player.xp,P.required(player.level),player.money),20,82)
    g.print(string.format("Forca: %d | Mana: %d | Resistencia: %d | Habilidade: %d",player.strength,player.mana,player.endurance,player.skill),20,110)
    local w=math.min(280,g.getWidth()-40)
    for i,choice in ipairs(choices) do
        local y=150+(i-1)*42
        g.setColor(0.17,0.23,0.34)
        g.rectangle("fill",20,y,w,34,5,5)
        g.setColor(1,1,1)
        g.print(i..". "..choice[1],30,y+7)
    end
    g.setColor(0.65,0.78,1)
    g.print("Outros despertados:",20,370)
    for i,npc in ipairs(npcs) do
        g.print(string.format("%s | Nivel %d | Rank %s",npc.name,npc.level,npc.rank),20,370+i*22)
    end
    g.setColor(0.9,0.94,1)
    g.printf(message,20,460,g.getWidth()-40)
end
function love.keypressed(key)
    local i=tonumber(key)
    if i and choices[i] then advance(choices[i][2]) end
end
function love.mousepressed(x,y,button)
    if button~=1 or x<20 or x>20+math.min(280,love.graphics.getWidth()-40) then return end
    for i,choice in ipairs(choices) do
        local top=150+(i-1)*42
        if y>=top and y<top+34 then advance(choice[2]); return end
    end
end
