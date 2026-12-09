-- Data-only graph format: shared references survive without executing Lua code.
local M={version=1,slots=3,maxBytes=8*1024*1024,maxNodes=200000}
local function checksum(s)
 local a,b=1,0
 for i=1,#s do a=(a+s:byte(i))%65521;b=(b+a)%65521 end
 return tostring(b*65536+a)
end
function M.encode(root)
 local seen,out,n={}, {},0
 local function put(s) out[#out+1]=s end
 local function value(v,depth)
  assert(depth<=100,"Save depth")
  local t=type(v)
  if t=="nil" then put("z")
  elseif t=="boolean" then put(v and "t" or "f")
  elseif t=="number" or t=="string" then
   if t=="number" then assert(v==v and math.abs(v)<math.huge,"Invalid number") end
   local s=t=="number" and string.format("%.17g",v) or v
   put((t=="number" and "n" or "s")..#s..":"..s)
  elseif t=="table" then
   if seen[v] then put("r"..seen[v]..":");return end
   n=n+1;assert(n<=M.maxNodes,"Save nodes");seen[v]=n
   local keys={}
   for k in pairs(v) do assert(type(k)=="number" or type(k)=="string","Invalid key");keys[#keys+1]=k end
   table.sort(keys,function(a,b) if type(a)==type(b) then return a<b end;return type(a)<type(b) end)
   put("o"..n..":"..#keys..":")
   for _,k in ipairs(keys) do value(k,depth+1);value(v[k],depth+1) end
  else error("Unsupported save type") end
 end
 value(root,0)
 local data=table.concat(out);assert(#data<=M.maxBytes,"Save too large")
 return data
end
function M.decode(data)
 assert(type(data)=="string" and #data<=M.maxBytes,"Invalid save size")
 local i,refs,entries=1,{},0
 local function integer()
  local a,b=data:find("^%d+:",i)
  assert(a and b-a<=10,"Invalid length")
  local n=tonumber(data:sub(a,b-1));i=b+1;return n
 end
 local function value(depth)
  assert(depth<=100,"Save depth")
  entries=entries+1;assert(entries<=M.maxNodes*4,"Save entries")
  local tag=data:sub(i,i);i=i+1
  if tag=="z" then return nil elseif tag=="t" then return true elseif tag=="f" then return false end
  if tag=="n" or tag=="s" then
   local n=integer();assert(n<=#data-i+1,"Truncated value")
   local s=data:sub(i,i+n-1);i=i+n
   if tag=="s" then return s end
   local v=tonumber(s);assert(v and v==v and math.abs(v)<math.huge,"Invalid number");return v
  elseif tag=="r" then local id=integer();assert(refs[id],"Invalid reference");return refs[id]
  elseif tag=="o" then
   local id,count=integer(),integer()
   assert(id==#refs+1 and id<=M.maxNodes and count<=M.maxNodes,"Invalid table")
   local t={};refs[id]=t
   for _=1,count do local k=value(depth+1);assert(type(k)=="number" or type(k)=="string","Invalid key");assert(t[k]==nil,"Duplicate key");local v=value(depth+1);assert(v~=nil,"Nil entry");t[k]=v end
   return t
  end
  error("Invalid tag")
 end
 local root=value(0);assert(i==#data+1,"Trailing data");return root
end
function M.validate(s)
 assert(type(s)=="table" and s.version==M.version,"Unsupported save version")
 for _,key in ipairs({"player","npcs","world","market","cities","guilds","families"}) do assert(type(s[key])=="table","Missing "..key) end
 assert(type(s.player.name)=="string" and type(s.player.age)=="number" and type(s.world.month)=="number" and type(s.generation)=="number","Invalid metadata")
 assert(type(s.rng)=="string","Missing RNG state")
 if s.battle then assert(s.battle.person==s.player and s.battle.status=="active","Invalid battle") end
 return s
end
local function path(slot,bank)
 assert(type(slot)=="number" and slot%1==0 and slot>=1 and slot<=M.slots,"Invalid slot")
 return "slot-"..slot.."-"..bank..".dat"
end
local function unpackBank(raw)
 assert(type(raw)=="string" and #raw<=M.maxBytes+128,"Invalid bank")
 local seq,hash,payload=raw:match("^DI1 (%d+) (%d+)\n(.*)$")
 seq=tonumber(seq);assert(seq and seq>=1 and seq<1e12 and checksum(payload)==hash,"Corrupt bank")
 return M.validate(M.decode(payload)),seq,payload
end
local function readBank(fs,slot,bank)
 local filename=path(slot,bank)
 local ok,raw=pcall(fs.read,filename)
 if not ok or not raw then return nil,nil,nil,fs.getInfo(filename)~=nil end
 local valid,s,seq,payload=pcall(unpackBank,raw)
 if valid then return s,seq,payload,true end
 return nil,nil,nil,true
end
function M.load(fs,slot)
 local a,sa,pa,ea=readBank(fs,slot,"a")
 local b,sb,pb,eb=readBank(fs,slot,"b")
 if a and (not b or sa>=sb) then return a,sa,pa,"a" end
 if b then return b,sb,pb,"b" end
 return nil,(ea or eb) and "Save corrompido ou incompativel." or "Vazio"
end
function M.write(fs,slot,state)
 local ok,payload=pcall(function() M.validate(state);return M.encode(state) end)
 if not ok then return false,tostring(payload) end
 local prior,seq,old,bank=M.load(fs,slot)
 if not prior and seq~="Vazio" then return false,seq end
 if old==payload then return true end
 local nextSeq=prior and seq+1 or 1
 local target=bank=="a" and "b" or "a"
 local raw="DI1 "..nextSeq.." "..checksum(payload).."\n"..payload
 local wrote,result=pcall(fs.write,path(slot,target),raw)
 if not wrote or not result then return false,"Falha ao gravar." end
 local restored,actual,actualPayload=readBank(fs,slot,target)
 if not restored or actual~=nextSeq or actualPayload~=payload then return false,"Falha na verificacao." end
 return true
end
return M
