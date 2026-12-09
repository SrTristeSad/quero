local F={}
F.__index=F
local slots={eyes=true,nose=true,mouth=true,hair=true,top=true,bottom=true,shoes=true,accessory=true}
local function valid(body,slot,part,x,y,s)
 return type(body)=="number" and body%1==0 and body>=1 and body<=15 and slots[slot] and type(part)=="number" and part%1==0 and part>=1 and part<=1000 and type(x)=="number" and math.abs(x)<=520 and type(y)=="number" and math.abs(y)<=520 and type(s)=="number" and s>=.1 and s<=5
end
local function key(b,k,p) return b..":"..k..":"..p end
function F.new() return setmetatable({entries={},revision=0},F) end
function F:get(b,k,p)
 local v=self.entries[key(b,k,p)]
 if not v then return {x=0,y=0,scale=1} end
 return {x=v.x,y=v.y,scale=v.scale}
end
function F:set(b,k,p,x,y,s)
 assert(valid(b,k,p,x,y,s),"invalid calibration")
 self.entries[key(b,k,p)]={x=x,y=y,scale=s};self.revision=self.revision+1
end
function F:remove(b,k,p)
 self.entries[key(b,k,p)]=nil;self.revision=self.revision+1
end
function F:encode()
 local lines={"AVATAR_FIT 1"};local keys={}
 for k in pairs(self.entries) do keys[#keys+1]=k end
 table.sort(keys)
 for _,k in ipairs(keys) do
  local v=self.entries[k]
  lines[#lines+1]=string.format("%s %.6f %.6f %.6f",k,v.x,v.y,v.scale)
 end
 return table.concat(lines,"\n").."\n"
end
function F.decode(text)
 if type(text)~="string" or #text>200000 or not text:match("^AVATAR_FIT 1\r?\n") then return nil,"invalid fit file" end
 local out=F.new();local first=true
 for line in text:gmatch("[^\r\n]+") do
  if first then first=false else
   local b,k,p,x,y,s=line:match("^(%d+):(%a+):(%d+) ([%-%.%d]+) ([%-%.%d]+) ([%-%.%d]+)$")
   b,p,x,y,s=tonumber(b),tonumber(p),tonumber(x),tonumber(y),tonumber(s)
   if not valid(b,k,p,x,y,s) or out.entries[key(b,k,p)] then return nil,"invalid fit row" end
   out:set(b,k,p,x,y,s)
  end
 end
 return out
end
function F.combine(base,manual,factor)
 return {x=(base.x+manual.x)*factor,y=(base.y+manual.y)*factor,scale=base.scale*manual.scale}
end
return F
