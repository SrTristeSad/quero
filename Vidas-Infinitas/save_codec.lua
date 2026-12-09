-- Bounded data-only codec, compatible with the original version-1 saves.
local M={}
local MAX_BYTES=16*1024*1024
local MAX_NODES=500000
local MAX_INTEGER=9007199254740991
local function integer(v)
 return type(v)=='number' and v==math.floor(v) and math.abs(v)<=MAX_INTEGER
end
local function quote(s)
 return '"'..s:gsub('[%z\1-\31\127\\"]',function(c)
  if c=='\\' or c=='"' then return '\\'..c end
  return string.format('\\%03d',c:byte())
 end)..'"'
end
function M.encode(value)
 local seen={}; local nodes=0
 local function encode(v,depth)
  nodes=nodes+1; assert(nodes<=MAX_NODES and depth<40,'save too complex')
  local t=type(v)
  if t=='string' then return quote(v) end
  if t=='boolean' then return tostring(v) end
  if t=='number' then assert(integer(v),'invalid number'); return string.format('%.0f',v) end
  assert(t=='table' and not seen[v],'invalid or cyclic table')
  seen[v]=true; local out={'{'}
  for k,x in pairs(v) do
   assert(type(k)=='string' or integer(k),'invalid key')
   out[#out+1]='['..encode(k,depth+1)..']='..encode(x,depth+1)..','
  end
  out[#out+1]='}'; seen[v]=nil; return table.concat(out)
 end
 local result=encode(value,0); assert(#result<=MAX_BYTES,'save too large'); return result
end
function M.decode(raw)
 if type(raw)~='string' or #raw>MAX_BYTES then return nil end
 local pos,nodes=1,0
 local function ws() local _,e=raw:find('^%s*',pos); pos=(e or pos-1)+1 end
 local function take(c) ws(); assert(raw:sub(pos,pos)==c,'token'); pos=pos+1 end
 local escapes={n='\n',r='\r',t='\t',a='\a',b='\b',f='\f',v='\v',['\\']='\\',['"']='"',['\n']='\n'}
 local function parse(depth)
  nodes=nodes+1; assert(nodes<=MAX_NODES and depth<40,'save too complex'); ws()
  local c=raw:sub(pos,pos)
  if c=='{' then
   local t={}; take('{'); ws()
   while raw:sub(pos,pos)~='}' do
    take('['); local key=parse(depth+1); assert(type(key)=='string' or integer(key),'key')
    assert(t[key]==nil,'duplicate key'); take(']'); take('='); t[key]=parse(depth+1); take(','); ws()
   end
   take('}'); return t
  elseif c=='"' then
   pos=pos+1; local out={}
   while true do
    local ch=raw:sub(pos,pos); assert(ch~='','unterminated string'); pos=pos+1
    if ch=='"' then break end
    if ch=='\\' then
     local e=raw:sub(pos,pos); pos=pos+1
     if e:match('%d') then
      local tail=raw:sub(pos,pos+1):match('^%d%d?') or ''; pos=pos+#tail
      local byte=tonumber(e..tail); assert(byte<=255,'invalid escape'); ch=string.char(byte)
     else ch=escapes[e]; assert(ch,'invalid escape') end
    end
    out[#out+1]=ch
   end
   return table.concat(out)
  elseif raw:sub(pos,pos+3)=='true' then pos=pos+4; return true
  elseif raw:sub(pos,pos+4)=='false' then pos=pos+5; return false
  else
   local a,b=raw:find('^%-?%d+',pos); assert(a,'number'); local v=tonumber(raw:sub(a,b)); pos=b+1; assert(integer(v),'invalid number'); return v
  end
 end
 local ok,value=pcall(function() local v=parse(0); ws(); assert(pos>#raw,'trailing content'); return v end)
 if ok then return value end
end
local function bounded(n,a,b) return integer(n) and n>=a and n<=b end
function M.validLife(s,maxJob)
 if type(s)~='table' or s.version~=1 or type(s.name)~='string' or type(s.background)~='string' or type(s.alive)~='boolean' or type(s.studied)~='boolean' then return false end
 if not bounded(s.age,0,105) or not bounded(s.actions,0,3) or not bounded(s.edu,0,16) or not bounded(s.job,0,maxJob) or not bounded(s.money,0,MAX_INTEGER) then return false end
 for _,k in ipairs({'health','happy','intel','strength','charisma'}) do if not bounded(s[k],0,100) then return false end end
 if type(s.npcs)~='table' or #s.npcs>120 or type(s.log)~='table' or #s.log>70 or not bounded(s.partner,0,#s.npcs) then return false end
 for k,n in pairs(s.npcs) do
  if not bounded(k,1,#s.npcs) or type(n)~='table' or type(n.name)~='string' or type(n.relation)~='string' or type(n.personality)~='string' or type(n.job)~='string' or type(n.alive)~='boolean' then return false end
  if not bounded(n.age,0,200) or not bounded(n.bond,0,100) or not bounded(n.health,0,100) or not bounded(n.money,0,MAX_INTEGER) then return false end
 end
 for k,e in pairs(s.log) do if not bounded(k,1,#s.log) or type(e)~='table' or not integer(e.age) or type(e.text)~='string' then return false end end
 return true
end
return M
