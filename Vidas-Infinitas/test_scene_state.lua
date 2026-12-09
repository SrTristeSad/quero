local M=require('scene_state')
local s=M.new(); assert(s.room==1 and s.pose=='idle')
assert(M.start(s,1)); assert(s.pose=='walk')
for i=1,20 do M.update(s,.1) end
assert(s.x==325 and s.y==205 and s.pose=='rest')
for i=1,25 do M.update(s,.1) end
assert(s.pose=='idle')
assert(M.select(s,2)); assert(s.x==215 and s.pose=='idle')
assert(M.start(s,2)); assert(s.facing==1)
assert(not M.select(s,99)); assert(not M.start(s,99))
M.update(s,10); assert(s.x<=227)
print('PASS: motion, arrival, pose timeout, room changes and invalid actions')
