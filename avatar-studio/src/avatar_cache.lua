-- Reusable LÖVE avatar texture cache. One shared renderer, bounded LRU.
local C=require("src.catalog")
local Life=require("src.life")
local Cache={}
Cache.__index=Cache
function Cache.key(look)
 local fields={}
 for _,k in ipairs(C.order) do
  fields[#fields+1]=tostring(look.selected[k] or 0)
  local c=look.colors and look.colors[k]
  fields[#fields+1]=c and string.format("%.17g,%.17g,%.17g",c[1],c[2],c[3]) or "-"
 end
 return table.concat(fields,"|")
end
function Cache.new(renderer,limit)
 limit=limit or 64
 assert(type(limit)=="number" and limit%1==0 and limit>=1 and limit<=256,"invalid cache limit")
 return setmetatable({renderer=renderer,limit=limit,entries={},count=0,clock=0,hits=0,misses=0},Cache)
end
function Cache:get(person,expression)
 local look=Life.appearance(person,expression)
 local key=Cache.key(look).."|fit:"..tostring(self.renderer.fit and self.renderer.fit.revision or 0)
 self.clock=self.clock+1
 local e=self.entries[key]
 if e then self.hits=self.hits+1;e.used=self.clock;return e.canvas end
 self.misses=self.misses+1
 local a=self.renderer
 local selected,colors,adjust=a.selected,a.colors,a.adjust
 local canvas=love.graphics.newCanvas(256,384,{format="rgba8",dpiscale=1})
 love.graphics.push("all")
 local ok,drawn=pcall(function()
  a:applyAppearance(look)
  love.graphics.setCanvas(canvas)
  love.graphics.origin()
  love.graphics.setShader()
  love.graphics.setScissor()
  love.graphics.setBlendMode("alpha","alphamultiply")
  love.graphics.clear(0,0,0,0)
  return a:draw(128,360,300)
 end)
 love.graphics.pop()
 a.selected,a.colors,a.adjust=selected,colors,adjust
 if not ok or not drawn then canvas:release();return nil,ok and "sprite pack unavailable" or drawn end
 if self.count>=self.limit then
  local oldest,stamp
  for k,v in pairs(self.entries) do if not stamp or v.used<stamp then oldest,stamp=k,v.used end end
  -- Drop the cache reference; callers may still hold a canvas.
  self.entries[oldest]=nil;self.count=self.count-1
 end
 self.entries[key]={canvas=canvas,used=self.clock}
 self.count=self.count+1
 return canvas
end
function Cache:draw(person,expression,x,y,scale)
 local canvas,err=self:get(person,expression)
 if not canvas then return false,err end
 love.graphics.push("all")
 love.graphics.setShader()
 love.graphics.setColor(1,1,1,1)
 love.graphics.setBlendMode("alpha","premultiplied")
 love.graphics.draw(canvas,x,y,0,scale or 1)
 love.graphics.pop()
 return true
end
function Cache:clear() self.entries={};self.count=0 end
return Cache
