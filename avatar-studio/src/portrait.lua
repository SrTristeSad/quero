-- Portrait framing follows anatomical head landmarks.
local P={}
function P.draw(renderer,size)
 local frame=renderer:portraitFrame(0,0,520)
 if not frame then return false end
 local scale=size/math.max(frame.w*1.9,frame.h*1.75)
 love.graphics.push("all")
 love.graphics.translate(size*.5,size*.45)
 love.graphics.scale(scale,scale)
 love.graphics.translate(-frame.x,-frame.y)
 local ok=renderer:draw(0,0,520)
 love.graphics.pop()
 return ok
end
function P.capture(renderer,size)
 size=size or 512
 assert(type(size)=="number" and size%1==0 and size>=64 and size<=2048,"invalid portrait size")
 local canvas=love.graphics.newCanvas(size,size,{format="rgba8",dpiscale=1})
 love.graphics.push("all")
 local ok,result=pcall(function()
  love.graphics.setCanvas(canvas)
  love.graphics.origin()
  love.graphics.setShader()
  love.graphics.setScissor()
  love.graphics.setBlendMode("alpha","alphamultiply")
  love.graphics.clear(0,0,0,0)
  return P.draw(renderer,size)
 end)
 love.graphics.pop()
 if not ok or not result then canvas:release();return nil,ok and "Sprite indisponivel." or result end
 return canvas
end
function P.export(renderer,path,size)
 local canvas,err=P.capture(renderer,size)
 if not canvas then return false,err end
 local ok,msg=pcall(function()
  local img=canvas:newImageData()
  img:mapPixel(function(x,y,r,g,b,a)
   if a==0 then return 0,0,0,0 end
   return math.min(1,r/a),math.min(1,g/a),math.min(1,b/a),a
  end)
  img:encode("png",path or "portrait.png")
 end)
 canvas:release()
 return ok,msg
end
return P
