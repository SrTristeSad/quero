-- Pure Lua keyframes, fixed 30 fps, no external dependencies.
local T={}
T.__index=T
T.fps=30
T.last=60
T.channels={"farA","farB","nearA","nearB","farLeg","farKnee","nearLeg","nearKnee"}
T.labels={"Ombro distante","Cotovelo distante","Ombro proximo","Cotovelo proximo","Quadril distante","Joelho distante","Quadril proximo","Joelho proximo"}
local defaults={-.15,.12,.18,-.10,0,0,0,0}
local function copy(a)
 local b={}
 for i=1,#T.channels do b[i]=a[i] end
 return b
end
function T.new()
 return setmetatable({keys={[0]=copy(defaults)},frame=0},T)
end
function T:sample(frame)
 frame=math.max(0,math.min(T.last,frame))
 local left,right
 for f in pairs(self.keys) do
  if f<=frame and (not left or f>left) then left=f end
  if f>=frame and (not right or f<right) then right=f end
 end
 if not left then return copy(self.keys[right]) end
 if not right or left==right then return copy(self.keys[left]) end
 local a,b=self.keys[left],self.keys[right]
 local t=(frame-left)/(right-left)
 local out={}
 for i=1,#T.channels do out[i]=a[i]+(b[i]-a[i])*t end
 return out
end
function T:seek(frame) self.frame=math.max(0,math.min(T.last,math.floor(frame+.5))) end
function T:add()
 if not self.keys[self.frame] then self.keys[self.frame]=self:sample(self.frame) end
end
function T:change(index,delta)
 assert(T.channels[index],"invalid channel")
 self:add()
 local a=self.keys[self.frame]
 a[index]=math.max(-math.pi,math.min(math.pi,a[index]+delta))
end
function T:remove()
 if self.frame==0 then return false end
 self.keys[self.frame]=nil
 return true
end
function T:encode()
 local lines={"AVATAR_TIMELINE 1 30 60"}
 for f=0,T.last do
  if self.keys[f] then
   local vals={tostring(f)}
   for _,v in ipairs(self.keys[f]) do vals[#vals+1]=string.format("%.6f",v) end
   lines[#lines+1]=table.concat(vals," ")
  end
 end
 return table.concat(lines,"\n").."\n"
end
function T.decode(text)
 if type(text)~="string" or #text>16000 then return nil,"Arquivo invalido" end
 local keys={}
 local first=true
 for line in text:gmatch("[^\r\n]+") do
  if first then
   if line~="AVATAR_TIMELINE 1 30 60" then return nil,"Versao invalida" end
   first=false
  else
   local vals={}
   for token in line:gmatch("%S+") do
    local v=tonumber(token)
    if not v or v~=v or math.abs(v)>1000 then return nil,"Numero invalido" end
    vals[#vals+1]=v
   end
   local f=vals[1]
   if #vals~=9 or not f or f%1~=0 or f<0 or f>T.last or keys[f] then return nil,"Quadro invalido" end
   local a={}
   for i=1,8 do
    if math.abs(vals[i+1])>math.pi+0.000001 then return nil,"Angulo invalido" end
    a[i]=vals[i+1]
   end
   keys[f]=a
  end
 end
 if first or not keys[0] then return nil,"Quadro inicial ausente" end
 return setmetatable({keys=keys,frame=0},T)
end
return T
