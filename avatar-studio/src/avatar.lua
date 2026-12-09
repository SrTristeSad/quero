local C = require("src.catalog")
local Anchors = require("src.anchors")
local Tint = require("src.tint")
local Fit = require("src.fit")
local GarmentFit = require("src.garment_fit")
local A = {}
A.__index=A
local order={"body","bottom","shoes","top","eyes","nose","mouth","hair","accessory"}
local function trim(data,r)
    local x,y,w,h=unpack(r)
    local l,t,rr,b=w,h,-1,-1
    for iy=0,h-1 do
        for ix=0,w-1 do
            local _,_,_,a=data:getPixel(x+ix,y+iy)
            if a>0.12 then l=math.min(l,ix); t=math.min(t,iy); rr=math.max(rr,ix); b=math.max(b,iy) end
        end
    end
    if rr<0 then return nil end
    l=math.max(0,l-3);t=math.max(0,t-3);rr=math.min(w-1,rr+3);b=math.min(h-1,b+3)
    return x+l,y+t,rr-l+1,b-t+1
end
function A.new()
    return setmetatable({sheets={},sprites={},selected={body=1,eyes=1,nose=1,mouth=1,hair=1},
        adjust={},colors={},mounted=false,shader=Tint.new(),fit=Fit.new()},A)
end
function A:mount(path)
    if self.mounted then return true end
    local ok,err=love.filesystem.mount(path,"avatar_pack")
    if not ok and love.filesystem.getInfo(path,"file") then
        local data=love.filesystem.newFileData(path)
        ok,err=love.filesystem.mount(data,"avatar_pack")
        if ok then self.packData=data end
    end
    if ok then self.mounted=true end
    return ok,err
end
function A:sprite(part)
    if not part then return end
    if self.sprites[part.id] then return self.sprites[part.id] end
    local s=self.sheets[part.sheet]
    if not s then
        local path="avatar_pack/"..C.sheets[part.sheet]
        if not love.filesystem.getInfo(path) then return nil end
        local data=love.image.newImageData(path)
        s={data=data,image=love.graphics.newImage(data)}
        self.sheets[part.sheet]=s
    end
    local x,y,w,h=trim(s.data,part.rect)
    if not x then return end
    local iw,ih=s.image:getDimensions()
    local sprite={image=s.image,quad=love.graphics.newQuad(x,y,w,h,iw,ih),w=w,h=h,x=x,y=y}
    self.sprites[part.id]=sprite
    return sprite
end
-- Accept a pure Lua appearance snapshot without replacing the shared sprite cache.
function A:applyAppearance(look)
    assert(type(look)=="table" and type(look.selected)=="table","invalid appearance")
    local selected,colors={},{}
    for _,k in ipairs(C.order) do
        local i=look.selected[k] or 0
        assert(type(i)=="number" and i%1==0 and i>=0 and i<=#C.parts[k] and (k~="body" or i>0),"invalid part")
        selected[k]=i
        local c=look.colors and look.colors[k]
        if c then
            colors[k]={}
            for j=1,3 do assert(type(c[j])=="number" and c[j]>=0 and c[j]<=1,"invalid color");colors[k][j]=c[j] end
        end
    end
    self.selected,self.colors,self.adjust=selected,colors,{}
    return self
end
function A:loadFits()
    local text=love.filesystem.read("calibration.avf")
    if not text then return true end
    local f,err=Fit.decode(text)
    if not f then return false,err end
    f.revision=self.fit.revision+1
    self.fit=f
    return true
end
function A:saveFit(k)
    local p=self.selected[k] or 0
    if k=="body" or p==0 then return false,"Selecione uma peca." end
    local old=self.fit:get(self.selected.body,k,p)
    local v=Fit.combine(old,self:offset(k),1)
    local ok,err=pcall(self.fit.set,self.fit,self.selected.body,k,p,v.x,v.y,v.scale)
    if not ok then return false,err end
    local written,msg=love.filesystem.write("calibration.avf",self.fit:encode())
    if not written then self.fit:set(self.selected.body,k,p,old.x,old.y,old.scale);return false,msg end
    self.adjust[k]=nil
    return true
end
function A:resetFit(k)
    local p=self.selected[k] or 0
    if k=="body" or p==0 then return false,"Selecione uma peca." end
    local old=self.fit:get(self.selected.body,k,p)
    self.fit:remove(self.selected.body,k,p)
    local ok,err=love.filesystem.write("calibration.avf",self.fit:encode())
    if not ok then self.fit:set(self.selected.body,k,p,old.x,old.y,old.scale);return false,err end
    self.adjust[k]=nil
    return true
end
function A:part(k) return C.parts[k][self.selected[k] or 0] end
function A:step(k,n)
    local min=k=="body" and 1 or 0
    local max=#C.parts[k]
    self.selected[k]=min+((self.selected[k] or min)-min+n)%(max-min+1)
    self.adjust[k]=nil
    if k=="body" then
        self.adjust={}
        self.selected.top=0;self.selected.bottom=0;self.selected.shoes=0;self.selected.accessory=0
    end
end
function A:offset(k)
    self.adjust[k]=self.adjust[k] or {x=0,y=0,scale=1}
    return self.adjust[k]
end
function A:randomize()
    self.selected.body=love.math.random(#C.parts.body)
    for _,k in ipairs({"eyes","nose","mouth","hair"}) do self.selected[k]=love.math.random(#C.parts[k]) end
    for _,k in ipairs({"top","bottom","shoes","accessory"}) do self.selected[k]=0 end
    self.adjust={}
end
-- Coordinates are provisional, normalized to the visible body rectangle.
-- Manual calibration is stored per slot. Clothing is opt-in until fitted.
function A:layout(cx,foot,maxH)
    local bp=self:part("body")
    local body=self:sprite(bp)
    if not body then return false end
    local heights={baby=0.36,child=0.62,teen=0.86,adult=1,senior=0.94}
    local h=maxH*(heights[bp.stage] or 1)
    local w=h*body.w/body.h
    local x,y=cx-w/2,foot-h
    local ba=self:offset("body")
    h=h*ba.scale;w=w*ba.scale
    x=cx-w/2+ba.x*maxH/520;y=foot-h+ba.y*maxH/520
    local slots=Anchors.slots(self.selected.body,body,x,y,w,h)
    slots.body={x+w/2,y+h/2,w,h}
    local accessory=self:part("accessory")
    if accessory then slots.accessory=slots[accessory.anchor] or slots.hand end
    return slots
end
function A:portraitFrame(cx,foot,maxH)
    local slots=self:layout(cx,foot,maxH)
    if not slots then return nil end
    local p=slots.portrait
    return {x=p[1],y=p[2],w=p[3],h=p[4]}
end
function A:draw(cx,foot,maxH)
    local slots=self:layout(cx,foot,maxH)
    if not slots then return false end
    love.graphics.push("all")
    for _,k in ipairs(order) do
        local p=self:part(k);local s=self:sprite(p)
        if s then
            local q=GarmentFit.resolve(k,self.selected[k],slots[k],slots.body[4]);local a=k=="body" and {x=0,y=0,scale=1} or Fit.combine(self.fit:get(self.selected.body,k,self.selected[k]),self:offset(k),maxH/520)
            -- Align lower garments by waistband, and hair by crown, rather than center.
            local originY=s.h/2
            if k=="bottom" then originY=s.h*.06 elseif k=="hair" then originY=s.h*.28 end
            local sw=q[3]*a.scale
            local sh=(q[4] or q[3]*s.h/s.w)*a.scale
            Tint.apply(self.shader,k,self.colors)
            love.graphics.setColor(1,1,1,1)
            love.graphics.draw(s.image,s.quad,q[1]+a.x,q[2]+a.y,0,sw/s.w,sh/s.h,s.w/2,originY)
        end
    end
    love.graphics.pop()
    return true
end
function A:save()
    local lines={"return {selected={"}
    for _,k in ipairs(C.order) do lines[#lines+1]=k.."="..(self.selected[k] or 0).."," end
    lines[#lines+1]="},adjust={"
    for _,k in ipairs(C.order) do local a=self:offset(k);lines[#lines+1]=string.format("%s={x=%.3f,y=%.3f,scale=%.3f},",k,a.x,a.y,a.scale) end
    lines[#lines+1]="},colors={"
    for _,k in ipairs(C.order) do local c=self.colors[k];if c then lines[#lines+1]=string.format("%s={%.3f,%.3f,%.3f},",k,c[1],c[2],c[3]) end end
    lines[#lines+1]="}}"
    return love.filesystem.write("character.lua",table.concat(lines,"\n"))
end
-- Only load the program's own numeric save format; never execute external Lua.
function A:load()
    local text=love.filesystem.read("character.lua")
    if not text then return false,"Nenhum personagem salvo." end
    local sel,adj,col=text:match("^return {selected={(.-)},adjust={(.-)},colors={(.-)}}%s*$")
    if not sel then return false,"Formato invalido." end
    local selected,adjust,colors={},{},{}
    for _,k in ipairs(C.order) do
        local i=tonumber(sel:match(k.."=(%d+),"))
        if not i or i>#C.parts[k] or (k=="body" and i<1) then return false,"Peca invalida." end
        selected[k]=i
        local x,y,s=adj:match(k.."={x=([%d.-]+),y=([%d.-]+),scale=([%d.-]+)},")
        x,y,s=tonumber(x),tonumber(y),tonumber(s)
        if not x or not y or not s or s<0.1 or s>5 then return false,"Ajuste invalido." end
        adjust[k]={x=x,y=y,scale=s}
        local r,g,b=col:match(k.."={([%d.]+),([%d.]+),([%d.]+)},")
        if r then colors[k]={tonumber(r),tonumber(g),tonumber(b)} end
    end
    self.selected,self.adjust,self.colors=selected,adjust,colors
    return true
end
return A
