-- Responsive immediate-mode UI for LÖVE 11.x.
local U={}
local art=require("art")
local colors={
 bg={.95,.96,.97},panel={1,1,1},ink={.12,.17,.23},muted={.36,.42,.49},
 line={.86,.89,.92},soft={.91,.94,.96},accent={.10,.38,.39},accentSoft={.87,.95,.93},
 white={1,1,1},danger={.66,.21,.23},warn={.62,.40,.12}
}
local function color(name) love.graphics.setColor(colors[name] or colors.ink) end
local function rect(name,x,y,w,h,r)
 color(name);love.graphics.rectangle("fill",x,y,w,h,r or 0,r or 0)
end
function U.load()
 U.fonts={}
 for k,v in pairs({small=13,body=16,heading=22,title=30,number=25}) do U.fonts[k]=love.graphics.newFont(v) end
 U.offsets={};U.hits={};U.areas={}
end
function U.begin()
 local w,h=love.graphics.getDimensions()
 U.mobile=w<h or w<600
 U.scale=U.mobile and math.min(w/360,h/620) or math.min(1,w/900,h/620)
 U.w=w/U.scale;U.h=h/U.scale
 U.hits={};U.areas={};U.active=nil
 love.graphics.clear(colors.bg)
 love.graphics.push();love.graphics.scale(U.scale)
end
function U.finish() love.graphics.setScissor();love.graphics.pop() end
function U.text(t,x,y,w,kind,tone,align)
 local f=U.fonts[kind or "body"]
 love.graphics.setFont(f);color(tone or "ink")
 love.graphics.printf(tostring(t),x,y,math.max(1,w),align or "left")
 local _,lines=f:getWrap(tostring(t),math.max(1,w))
 return math.max(1,#lines)*f:getHeight()
end
function U.panel(x,y,w,h) rect("panel",x,y,w,h,12) end
function U.rule(x,y,w) rect("line",x,y,w,1) end
function U.button(t,x,y,w,h,fn,style,enabled,icon)
 if w<=0 then return end
 local mx,my=love.mouse.getPosition();mx=mx/U.scale;my=my/U.scale
 local a=U.active
 local visible=not a or (y+h>a.y and y<a.y+a.h)
 local over=enabled~=false and visible and mx>=x and mx<x+w and my>=y and my<y+h and (not a or (my>=a.y and my<a.y+a.h))
 local fill=style=="primary" and "accent" or style=="selected" and "accentSoft" or "soft"
 if over and style~="primary" then fill="accentSoft" end
 if enabled==false then fill="bg" end
 rect(fill,x,y,w,h,7)
 local f=U.fonts.small
 local inset=icon and 32 or 6
 local _,lines=f:getWrap(t,w-inset-6)
 local th=#lines*f:getHeight()
 if icon then art.icon(icon,x+7,y+(h-18)/2,18,enabled==false and colors.muted or style=="primary" and colors.white or colors.accent) end
 U.text(t,x+inset,y+math.max(3,(h-th)/2),w-inset-6,"small",enabled==false and "muted" or style=="primary" and "white" or style=="danger" and "danger" or "ink","center")
 if enabled~=false and visible then
  local top=a and math.max(y,a.y) or y
  local bottom=a and math.min(y+h,a.y+a.h) or y+h
  U.hits[#U.hits+1]={x=x,y=top,w=w,h=bottom-top,fn=fn}
 end
end
function U.bar(label,value,x,y,w)
 U.text(label,x,y,w-54,"small","muted")
 U.text(value.."/100",x+w-54,y,54,"small","ink","right")
 rect("soft",x,y+22,w,7,4)
 rect("accent",x,y+22,w*math.max(0,math.min(100,value))/100,7,4)
end
function U.region(id,x,y,w,h)
 local a={id=id,x=x,y=y,w=w,h=h}
 U.areas[#U.areas+1]=a;U.active=a
 local offset=U.offsets[id] or 0
 love.graphics.setScissor(x*U.scale,y*U.scale,w*U.scale,h*U.scale)
 return y-offset
end
function U.endRegion(bottom)
 local a=U.active
 local max=math.max(0,bottom-a.y+(U.offsets[a.id] or 0)-a.h)
 a.max=max;U.offsets[a.id]=math.min(max,U.offsets[a.id] or 0)
 love.graphics.setScissor();U.active=nil
 if max>0 then
  local thumb=math.max(20,a.h*a.h/(a.h+max))
  rect("line",a.x+a.w-4,a.y+(a.h-thumb)*(U.offsets[a.id]/max),4,thumb,2)
 end
end
function U.scroll(x,y,dy)
 x=x/U.scale;y=y/U.scale
 for i=#U.areas,1,-1 do
  local a=U.areas[i]
  if x>=a.x and x<a.x+a.w and y>=a.y and y<a.y+a.h then
   U.offsets[a.id]=math.max(0,math.min(a.max or 0,(U.offsets[a.id] or 0)-dy*54));return
  end
 end
end
function U.touchStart(id,x,y)
 if U.touch then return end
 local area
 for i=#U.areas,1,-1 do
  local a=U.areas[i];local lx,ly=x/U.scale,y/U.scale
  if lx>=a.x and lx<a.x+a.w and ly>=a.y and ly<a.y+a.h then area=a.id;break end
 end
 U.touch={id=id,x=x,y=y,last=y,area=area,drag=false}
end
function U.touchMove(id,x,y)
 local t=U.touch
 if not t or t.id~=id then return end
 if not t.drag and math.max(math.abs(x-t.x),math.abs(y-t.y))>8*U.scale then t.drag=true end
 if t.drag and t.area then
  for _,a in ipairs(U.areas) do
   if a.id==t.area then
    U.offsets[a.id]=math.max(0,math.min(a.max or 0,(U.offsets[a.id] or 0)+(t.last-y)/U.scale))
    break
   end
  end
 end
 t.last=y
end
function U.touchEnd(id,x,y)
 local t=U.touch
 if not t or t.id~=id then return end
 U.touchMove(id,x,y);U.touch=nil
 if not t.drag then return U.press(x,y) end
end
function U.reset(id) U.offsets[id]=0 end
function U.press(x,y)
 x=x/U.scale;y=y/U.scale
 for i=#U.hits,1,-1 do local a=U.hits[i];if x>=a.x and x<a.x+a.w and y>=a.y and y<a.y+a.h then a.fn();return true end end
 return false
end
return U
