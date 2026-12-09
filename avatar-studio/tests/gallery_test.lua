local G=require("src.gallery")
local people={}
for i=1,48 do people[i]={seed=i,age=(i-1)%6} end
local function stage(age) return G.filters[age+1] end
local g=G.new(people,stage,8)
assert(g:pages()==6 and #g:visible()==8)
g:move(99);assert(g.page==6 and g:visible()[1].seed==41)
g:move(-99);assert(g.page==1)
g:cycle();assert(g.page==1 and g:pages()==1 and #g:visible()==8)
for _,p in ipairs(g:visible()) do assert(stage(p.age)=="baby") end
local empty=G.new({},stage,8)
assert(empty:pages()==1 and #empty:visible()==0)
empty:move(5);assert(empty.page==1)
print("gallery pagination/filter tests passed")
