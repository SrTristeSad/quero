-- Full stack integration test, plus headless UI smoke test.
local M=require('presentation')
math.randomseed(1202)
local function resolve(s)
 local event=M.pending(s)
 if event then
  for i,o in ipairs(event.options) do if o.enabled then assert(M.choose(s,i)); return end end
  error('event has no available choice')
 end
end
for run=1,12 do
 local s=M.new()
 while s.alive do
  resolve(s)
  M.act(s,'study'); M.act(s,'rest')
  if s.age>=18 then M.act(s,'job',2) else M.act(s,'exercise') end
  assert(M.advance(s))
  assert(s.money>=0 and s.economy.debt>=0)
  assert(s.actions>=0 and s.actions<=3)
  local copy=assert(M.decode(M.encode(s)))
  assert(copy.age==s.age and copy.uid==s.uid and copy.generation==s.generation)
  s=copy
 end
end
local invalid=M.new(); invalid.events.pending={id='unknown_event',target=0}
assert(not M.decode(M.encode(invalid)))
local memory={}; local width,height=1100,720
local function noop() end
local g=setmetatable({
 getDimensions=function() return width,height end,
 newFont=function() return {getWrap=function(_,text,w) return w,{text} end} end
},{__index=function() return noop end})
love={graphics=g,mouse={getPosition=function() return 0,0 end},filesystem={read=function(k) return memory[k] end,write=function(k,v) memory[k]=v; return true end}}
dofile('main.lua')
love.load(); love.draw()
for i=1,7 do love.mousepressed(330+(i-1)*63,129,1,false); love.draw() end
width,height=480,800; love.draw()
for i=1,7 do local c=(i-1)%4; local r=math.floor((i-1)/4); love.touchpressed(1,60+c*116,165+r*42); love.draw() end
love.touchpressed(1,220,117); love.draw()
love.touchpressed(1,390,117); love.draw()
local s=assert(M.decode(memory['life.save'])); s.events.pending={id='course',target=0}; s.age=18; s.money=0
memory['life.save']=M.encode(s); love.load(); love.draw()
love.touchpressed(1,220,442); love.draw()
assert(not M.pending(assert(M.decode(memory['life.save']))))
love=nil
print('PASS: full-stack lives, invalid event recovery, desktop and mobile draw callbacks')
