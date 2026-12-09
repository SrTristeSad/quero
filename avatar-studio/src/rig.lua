local D=require("src.rig_data")
local Pose=require("src.pose")
local Tint=require("src.tint")
local Timeline=require("src.timeline")
local Garments=require("src.garments")
local R={}
R.__index=R
function R.new(avatar) return setmetatable({avatar=avatar,mode=1,time=0,playing=true,debug=false,custom=false,timeline=Timeline.new(),cursor=0,blink=false,talk=false,clothes=true,garments=Garments.new(avatar)},R) end
function R:update(dt)
 if not self.playing then return end
 self.time=(self.time+math.min(dt,.1))%3600
 if self.custom then
  self.cursor=(self.cursor+dt*Timeline.fps)%(Timeline.last+1)
  self.timeline:seek(self.cursor)
 end
end
function R:seek(frame)
 self.timeline:seek(frame);self.cursor=self.timeline.frame;self.playing=false
end
function R:setCustom(value)
 self.custom=value
 self.playing=false
 self.time=0
 self:seek(self.timeline.frame)
end
function R:step() self.mode=self.mode%#Pose.names+1;self.time=0 end
local function angle(x,y) return math.atan2 and math.atan2(y,x) or math.atan(y,x) end
function R:draw(cx,foot,height)
 local a=self.avatar
 if not a:sprite(D.torso) then return false end
 local p=Pose.solve(self.custom and 1 or self.mode,self.time,self.custom and self.timeline:sample(self.playing and math.min(self.cursor,Timeline.last) or self.timeline.frame) or nil)
 local function render(id,root,tip,scale,rotation,category)
  local d=D[id];local s=a:sprite(d)
  if not s then return end
  local ox,oy=d.root[1]-s.x,d.root[2]-s.y
  local rot=rotation or 0
  if tip and d.tip then
   local dx,dy=d.tip[1]-d.root[1],d.tip[2]-d.root[2]
   local tx,ty=tip.x-root.x,tip.y-root.y
   scale=math.sqrt(tx*tx+ty*ty)/math.sqrt(dx*dx+dy*dy)
   rot=angle(tx,ty)-angle(dx,dy)
  end
  Tint.apply(a.shader,category or "body",a.colors)
  love.graphics.setColor(1,1,1,1)
  love.graphics.draw(s.image,s.quad,root.x,root.y,rot,scale,scale,ox,oy)
 end
 local function feature(k,x,y,width,originY,vertical)
  local s=a:sprite(a:part(k));if not s then return end
  local o=a:offset(k);local scale=width/s.w*o.scale
  Tint.apply(a.shader,k,a.colors);love.graphics.setColor(1,1,1,1)
  love.graphics.draw(s.image,s.quad,x+o.x,y+o.y,0,scale,scale*(vertical or 1),s.w/2,s.h*(originY or .5))
 end
 love.graphics.push("all")
 local scale=height/620
 love.graphics.translate(cx,foot-70*scale)
 love.graphics.scale(scale)
 render("thighFar",p.farH,p.farK)
 render("shinFar",p.farK,p.farF)
 render("footFar",p.farF,nil,.33,0)
 render("upperFar",p.farS,p.farE)
 render("lowerFar",p.farE,p.farW)
 render("handFar",p.farW,nil,.30,0)
 render("thighNear",p.nearH,p.nearK)
 render("shinNear",p.nearK,p.nearF)
 render("footNear",p.nearF,nil,.33,0)
 render("torso",p.hip,nil,.36,0)
 render("hips",{x=p.hip.x,y=p.hip.y-9},nil,.36,0,"accessory")
 render("upperNear",p.nearS,p.nearE)
 render("lowerNear",p.nearE,p.nearW)
 if self.clothes then
  self.garments:draw("bottom",p)
  self.garments:draw("top",p)
 end
 render("head",p.head,nil,.36,0)
 -- The head includes a neck; the separate neck is catalogued but not stacked.
 local hx,hy=p.head.x,p.head.y
 local blinkPhase=self.time%4.2
 local eyeScale=self.blink and blinkPhase<.18 and (.12+.88*math.abs(blinkPhase-.09)/.09) or 1
 feature("eyes",hx+8,hy-74,52,.5,eyeScale)
 feature("nose",hx+19,hy-59,15)
 feature("mouth",hx+14,hy-42,31,.5,self.talk and (.65+.65*math.abs(math.sin(self.time*13))) or 1)
 feature("hair",hx,hy-106,105,.28)
 if p.hand=="handNear" then
  render(p.hand,p.nearW,nil,.30,0)
 else
  -- Rotate gesture art to follow the forearm orientation relative to a raised arm.
  render(p.hand,p.nearW,nil,.30,angle(p.nearW.x-p.nearE.x,p.nearW.y-p.nearE.y)+.65)
 end
 love.graphics.setShader()
 if self.debug then
  love.graphics.setColor(.15,.65,.95,.9)
  love.graphics.setLineWidth(2)
  for _,chain in ipairs({{"farS","farE","farW"},{"nearS","nearE","nearW"},{"farH","farK","farF"},{"nearH","nearK","nearF"}}) do
   for i=1,#chain-1 do local q,r=p[chain[i]],p[chain[i+1]];love.graphics.line(q.x,q.y,r.x,r.y) end
   for _,key in ipairs(chain) do local q=p[key];love.graphics.circle("fill",q.x,q.y,4) end
  end
 end
 love.graphics.pop()
 return true
end
return R
