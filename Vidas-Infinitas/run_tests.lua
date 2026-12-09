-- Run from the project directory with Lua 5.1+ or texlua.
local files={'tests.lua','test_family.lua','test_economy.lua','test_career.lua','test_wellness.lua','test_social.lua','test_events.lua','test_world.lua','test_enterprise.lua','test_presentation.lua','test_stability.lua','test_family_edges.lua','test_alpha.lua','test_stories.lua','test_parenting.lua','test_npc_life.lua','test_civic.lua','test_leisure.lua','test_fame.lua','test_romance.lua','test_circles.lua','test_ambitions.lua','test_scene_state.lua'}
local failed=0
for _,file in ipairs(files) do
 print('=== '..file..' ===')
 local ok,err=pcall(dofile,file)
 if not ok then failed=failed+1; print('FAIL: '..tostring(err)) end
end
print('Suites: '..#files..' | Failed: '..failed)
if failed>0 then os.exit(1) end
