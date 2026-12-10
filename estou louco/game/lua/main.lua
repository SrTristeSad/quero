-- SPDX-License-Identifier: GPL-3.0-or-later
-- Estou Louco: own content, layered over the native EDGE HUD.
-- No changes to combat, levels, weapons or balance.
local original_draw = assert(draw_all, "EDGE base HUD unavailable")
local original_begin = begin_level
local state = { first_frame = true, entered = false }
local function reset_level()
    state.first_frame = true
    state.entered = true
end

function begin_level()
    if original_begin then original_begin() end
    reset_level()
    sys.print("ESTOU_LOUCO_LEVEL_OK")
end

function draw_all()
    original_draw()
    if state.first_frame then
        state.first_frame = false
        sys.print("ESTOU_LOUCO_LUA_FRAME_OK")
    end
end

sys.print("ESTOU_LOUCO_LUA_LOADED")
