-- Isolated UI gesture test with mocked LÖVE functions.
local w,h=360,640
local function noop() end
love={graphics={newFont=function(size) return {getHeight=function() return size+2 end,getWrap=function(_,s,ww) return ww,{s} end} end,getDimensions=function() return w,h end,setColor=noop,rectangle=noop,clear=noop,push=noop,pop=noop,scale=noop,setFont=noop,printf=noop,setScissor=noop},mouse={getPosition=function() return 0,0 end}}
local U=require('ui')
U.load()
local clicks=0
local function hit() clicks=clicks+1 end
for _,size in ipairs({{320,568},{360,640},{390,844},{414,896},{768,1024},{900,620},{1280,800}}) do
 w,h=size[1],size[2];U.reset('test');U.begin()
 assert(U.h>=619.99 and U.w>=(U.mobile and 359.99 or 899.99))
 assert(U.mobile==(w<h or w<600))
 local y=U.region('test',20,100,200,150)
 U.button('tap',20,y,100,44,hit)
 U.button('disabled',20,y+48,100,44,hit,nil,false)
 U.endRegion(y+500);U.finish()
 local k=U.scale;local before=clicks
 U.touchStart(1,40*k,120*k);U.touchEnd(1,40*k,120*k)
 assert(clicks==before+1)
 U.touchStart(1,40*k,120*k);U.touchStart(2,40*k,120*k)
 U.touchEnd(2,40*k,120*k);assert(clicks==before+1)
 U.touchMove(1,40*k,40*k);U.touchEnd(1,40*k,40*k)
 assert(clicks==before+1 and math.abs(U.offsets.test-80)<.001)
 U.touchStart(3,40*k,120*k);U.touchMove(3,40*k,-1000*k);U.touchEnd(3,40*k,-1000*k)
 assert(U.offsets.test==350 and clicks==before+1)
 U.touchStart(4,40*k,120*k);U.touchMove(4,40*k,1000*k);U.touchEnd(4,40*k,1000*k)
 assert(U.offsets.test==0 and clicks==before+1)
 U.touchStart(5,40*k,170*k);U.touchEnd(5,40*k,170*k)
 assert(clicks==before+1)
end
print('OK: 7 sizes; tap, drag, secondary touch, scroll bounds, disabled controls')
