local C = require("src.catalog")
local A = {}
A.__index=A
local order={"body","bottom","shoes","top","eyes","nose","mouth","hair","accessory"}
local function trim(data,r)
    local x,y,w,h=unpack(r)
    local l,t,rr,b=w,h,-1,-1
    for iy=0,h-1,2 do
        for ix=0,w-1,2 do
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
        adjust={},colors={},mounted=false},A)
end
function A:mount(path)
    if self.mounted then return true end
    local ok,err=love.filesystem.mount(path,"avatar_pack")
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
    local sprite={image=s.image,quad=love.graphics.newQuad(x,y,w,h,iw,ih),w=w,h=h}
    self.sprites[part.id]=sprite
    return sprite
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
function A:draw(cx,foot,maxH)
    local bp=self:part("body")
    local body=self:sprite(bp)
    if not body then return false end
    local heights={baby=0.36,child=0.62,teen=0.86,adult=1,senior=0.94}
    local h=maxH*(heights[bp.stage] or 1)
    local w=h*body.w/body.h
    local x,y=cx-w/2,foot-h
    local headY=bp.stage=="baby" and 0.15 or 0.087
    local headX=bp.stage=="baby" and 0.48 or 0.51
    local headW=bp.stage=="baby" and w*0.48 or h*0.125
    local headH=bp.stage=="baby" and h*0.29 or h*0.145
    local hx,hy=x+w*headX,y+h*headY
    local slots={
        body={cx,y+h/2,w,h},
        eyes={hx,hy,headW*0.77},
        nose={hx+headW*0.06,hy+headH*0.20,headW*0.21},
        mouth={hx+headW*0.04,hy+headH*0.36,headW*0.43},
        hair={hx,hy-headH*0.35,headW*1.22},
        top={cx,y+h*0.32,w*0.83},
        bottom={cx,y+h*0.62,w*0.78},
        shoes={cx,foot-h*0.035,w*0.75},
        accessory={hx,hy,headW}
    }
    love.graphics.push("all")
    for _,k in ipairs(order) do
        local p=self:part(k);local s=self:sprite(p)
        if s then
            local q=slots[k];local a=self:offset(k)
            local sw=q[3]*a.scale
            local sh=(q[4] or q[3]*s.h/s.w)*a.scale
            local col=self.colors[k] or {1,1,1}
            love.graphics.setColor(col[1],col[2],col[3],1)
            love.graphics.draw(s.image,s.quad,q[1]+a.x,q[2]+a.y,0,sw/s.w,sh/s.h,s.w/2,s.h/2)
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
