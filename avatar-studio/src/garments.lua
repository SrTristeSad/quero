-- Textured grid mesh over the existing rig; no new artwork required.
local Skin=require("src.skinning")
local Pose=require("src.pose")
local Tint=require("src.tint")
local G={}
G.__index=G
-- The garment sheets are frontal; these are adjustable initial fits, not authored rig meshes.
local tops={
 {w=104,h=130,sleeve=0}, {w=152,h=151,sleeve=1},
 {w=156,h=158,sleeve=1,long=true}, {w=151,h=151,sleeve=1},
 {w=158,h=158,sleeve=1,long=true}, {w=160,h=158,sleeve=1,long=true},
 {w=148,h=105,sleeve=1}, {w=151,h=151,sleeve=1}
}
local bottoms={
 {w=107,h=81}, {w=105,h=130}, {w=104,h=223,long=true},
 {w=109,h=222,long=true}, {w=105,h=124}, {w=125,h=124,skirt=true}
}
local rest=Pose.solve(1,0,{-.15,.12,.18,-.10,0,0,0,0})
function G.new(avatar)
 local uv,indices=Skin.grid(16,20)
 return setmetatable({avatar=avatar,uv=uv,indices=indices,cache={}},G)
end
function G:draw(kind,pose)
 local a=self.avatar
 local profile=(kind=="top" and tops or bottoms)[a.selected[kind] or 0]
 local part=a:part(kind)
 if not profile or not part then return false end
 local sprite=a:sprite(part)
 if not sprite then return false end
 local o=a:offset(kind)
 local mesh=self.cache[kind]
 if not mesh then
  mesh=love.graphics.newMesh(#self.uv,"triangles","dynamic")
  mesh:setVertexMap(self.indices)
  self.cache[kind]=mesh
 end
 mesh:setTexture(sprite.image)
 local iw,ih=sprite.image:getDimensions()
 local w,h=profile.w*o.scale,profile.h*o.scale
 local cx=(kind=="top" and 0 or 0)+o.x
 local top=(kind=="top" and rest.nearS.y-18 or rest.hip.y-16)+o.y
 local transforms=Skin.transforms(rest,pose)
 local vertices={}
 for i,uv in ipairs(self.uv) do
  local u,v=uv[1],uv[2]
  local x,y=cx+(u-.5)*w,top+v*h
  x,y=Skin.point(x,y,Skin.weights(kind,u,v,profile),transforms)
  -- Inset UVs to prevent sampling other atlas regions.
  vertices[i]={x,y,(sprite.x+.5+u*(sprite.w-1))/iw,(sprite.y+.5+v*(sprite.h-1))/ih,1,1,1,1}
 end
 mesh:setVertices(vertices)
 Tint.apply(a.shader,kind,a.colors)
 love.graphics.setColor(1,1,1,1)
 love.graphics.draw(mesh)
 return true
end
return G
