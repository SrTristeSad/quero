-- Run all test suites using a fresh module cache for each suite.
local failures=0
for _,file in ipairs({'test.lua','test_ui.lua','test_presentation.lua','test_save.lua','test_clock.lua','test_population.lua','test_households.lua','test_economy.lua','test_school.lua','test_urban.lua','test_routes.lua','test_transport.lua','test_sites.lua'}) do
    print('Running '..file)
    for _,name in ipairs({'sim','ui','art','soundscape','save_store'}) do package.loaded[name]=nil end
    local ok,err=pcall(dofile,file)
    if not ok then failures=failures+1; io.stderr:write(file..': '..tostring(err)..'\n') end
end
if failures>0 then os.exit(1) end
print('All test suites passed.')
