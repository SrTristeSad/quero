-- Estou Louco: sample local script, runs in the real C engine.
local previous_map, previous_episode, previous_tick
function on_tick(tick)
    local player = doom.player()
    if not player then return end
    if previous_map ~= player.map or previous_episode ~= player.episode or (previous_tick and tick < previous_tick) then
        previous_map, previous_episode = player.map, player.episode
        doom.message("ESTOU LOUCO - LUA ATIVO")
        print(("LUA_LEVEL episode=%d map=%d"):format(player.episode, player.map))
    end
    previous_tick = tick
end
