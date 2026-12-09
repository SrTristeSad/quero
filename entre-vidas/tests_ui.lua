-- Headless navigation smoke test. Does not replace real graphical validation.
local width,height=900,620
local mx,my=0,0
local files={}
local function noop() end
love={
 graphics={
  newFont=function(size)
   return {getHeight=function() return size+2 end,getWrap=function(_,text,w)
    local chars=math.max(1,math.floor(w/(size*.52)))
    local lines={}
    for i=1,math.max(1,#text),chars do lines[#lines+1]=text:sub(i,i+chars-1) end
    return w,lines
   end}
  end,
  getDimensions=function() return width,height end,
  setColor=noop,rectangle=noop,clear=noop,push=noop,pop=noop,scale=noop,
  setFont=noop,printf=noop,setScissor=noop,translate=noop,ellipse=noop,line=noop,circle=noop,setLineWidth=noop,setLineJoin=noop
 },
 mouse={getPosition=function() return mx,my end},
 filesystem={read=function(p) return files[p] end,write=function(p,v) files[p]=v;return true end}
}
require("main")
local U=require("ui")
local save=require("save")
love.load()
local function draw()
 love.draw()
 for _,hit in ipairs(U.hits) do
  assert(hit.w>0 and hit.h>0)
  assert(hit.x>=0 and hit.y>=0 and hit.x+hit.w<=U.w+.01 and hit.y+hit.h<=U.h+.01,"hit outside window")
 end
end
local function click(x,y)
 mx=x*U.scale;my=y*U.scale
 love.mousepressed(mx,my,1);draw()
end
draw()
assert(#U.hits==3)
local start=U.hits[3]
click(start.x+start.w/2,start.y+start.h/2)
assert(save.load(love.filesystem))
for i=1,8 do click(100,110+(i-1)*38) end
click(100,110+38)
mx=500;my=400
love.wheelmoved(0,-20);draw()
assert((U.offsets.content or 0)>0)
love.wheelmoved(0,20);draw()
click(100,420)
local state=assert(save.load(love.filesystem));assert(state.week==2)
width,height=1280,800;draw()
assert(#U.areas==2)
width,height=700,500;draw()
assert(U.scale<1)
width,height=900,620;draw()
click(100,470)
click(100,470) -- confirm entering character creation, but keep old life
assert(#U.hits==4)
local back=U.hits[4];click(back.x+back.w/2,back.y+back.h/2)
local restored=assert(save.load(love.filesystem));assert(restored.week==2)
print("OK: creation, navigation, scrolling, resize, week advance and autosave")
