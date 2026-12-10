-- JSON codec, LuaJIT compatible.
local M = {null = {}}
local function quote(s)
 return '"' .. s:gsub('[%z\1-\31\\"]', function(c)
  local escapes = {['"']='\\"',['\\']='\\\\',['\n']='\\n',['\r']='\\r',['\t']='\\t',['\b']='\\b',['\f']='\\f'}
  return escapes[c] or string.format('\\u%04x', c:byte())
 end) .. '"'
end
function M.encode(v)
 local t = type(v)
 if v == M.null or v == nil then return 'null' end
 if t == 'string' then return quote(v) end
 if t == 'number' then assert(v == v and math.abs(v) ~= math.huge); return tostring(v) end
 if t == 'boolean' then return tostring(v) end
 assert(t == 'table', 'Unsupported JSON type')
 local n, count, array = #v, 0, true
 for k in pairs(v) do count = count + 1; if type(k) ~= 'number' or k < 1 or k > n or k%1 ~= 0 then array=false end end
 local parts = {}
 if array and count == n then
  for i=1,n do parts[i]=M.encode(v[i]) end
  return '['..table.concat(parts, ',')..']'
 end
 for k,x in pairs(v) do assert(type(k)=='string'); parts[#parts+1]=quote(k)..':'..M.encode(x) end
 return '{'..table.concat(parts, ',')..'}'
end
local function utf(n)
 if n<128 then return string.char(n) end
 if n<2048 then return string.char(192+math.floor(n/64),128+n%64) end
 if n<65536 then return string.char(224+math.floor(n/4096),128+math.floor(n/64)%64,128+n%64) end
 return string.char(240+math.floor(n/262144),128+math.floor(n/4096)%64,128+math.floor(n/64)%64,128+n%64)
end
function M.decode(s)
 local i=1
 local function ws() while s:sub(i,i):match('%s') do i=i+1 end end
 local function fail() error('Invalid JSON at byte '..i) end
 local function str()
  i=i+1; local out={}
  while i<=#s do
   local c=s:sub(i,i); i=i+1
   if c=='"' then return table.concat(out) end
   if c=='\\' then
    c=s:sub(i,i); i=i+1
    if c=='u' then
     local n=tonumber(s:sub(i,i+3),16); if not n then fail() end; i=i+4
     if n>=0xD800 and n<=0xDBFF and s:sub(i,i+1)=='\\u' then
      local lo=tonumber(s:sub(i+2,i+5),16)
      if lo and lo>=0xDC00 and lo<=0xDFFF then n=0x10000+(n-0xD800)*1024+lo-0xDC00; i=i+6 end
     end
     if n>=0xD800 and n<=0xDFFF then n=0xFFFD end
     c=utf(n)
    else
     local e={['"']='"',['\\']='\\',['/']='/',b='\b',f='\f',n='\n',r='\r',t='\t'}; c=e[c]; if not c then fail() end
    end
   elseif c:byte()<32 then fail() end
   out[#out+1]=c
  end
  fail()
 end
 local value
 value=function()
  ws(); local c=s:sub(i,i)
  if c=='"' then return str() end
  if c=='[' or c=='{' then
   local obj=c=='{'; local close=obj and '}' or ']'; local r={}; i=i+1; ws()
   if s:sub(i,i)==close then i=i+1; return r end
   while true do
    ws(); local k
    if obj then if s:sub(i,i)~='"' then fail() end; k=str(); ws(); if s:sub(i,i)~=':' then fail() end; i=i+1 end
    local v=value(); if obj then r[k]=v else r[#r+1]=v end
    ws(); c=s:sub(i,i); i=i+1
    if c==close then return r end; if c~=',' then fail() end
   end
  end
  for _,a in ipairs({'true','false','null'}) do if s:sub(i,i+#a-1)==a then i=i+#a; if a=='null' then return M.null else return a=='true' end end end
  local n=s:sub(i):match('^%-?%d+%.?%d*[eE]?[+-]?%d*'); if n and tonumber(n) then i=i+#n; return tonumber(n) end
  fail()
 end
 local r=value(); ws(); if i<=#s then fail() end; return r
end
return M
