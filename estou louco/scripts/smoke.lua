-- Automated integration test: runs inside the actual Doom game loop.
local last
local count = 0
function on_tick(tick)
    local p = assert(doom.player(), "player unavailable")
    assert(p.map == 1 and p.episode >= 1, "wrong map")
    assert(type(p.health) == "number" and p.health > 0, "invalid health")
    assert(p.tick == tick, "tick mismatch")
    if last then assert(tick == last + 1, "missing callback") end
    assert(doom.heal(0), "heal API failed")
    doom.message("LUA SMOKE TEST")
    last = tick
    count = count + 1
    if count == 105 then print("LUA_ASSERTIONS_OK") end
end
