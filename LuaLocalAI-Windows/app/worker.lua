require('love.filesystem')
require('love.thread')
local json=require('json')
local req,res=love.thread.getChannel('req'),love.thread.getChannel('res')
local function emit(x) res:push(json.encode(x)) end
local function prepare()
 local path=love.filesystem.getSourceBaseDirectory()..'/models/model.gguf'
 local f=assert(io.open(path,'rb'),'Modelo ausente: '..path)
 f:close(); return path
end
local bridge
local ok,err=pcall(function()
 bridge=require('bridge'); assert(bridge.lib.ai_load(prepare())==1,bridge.ffi.string(bridge.lib.ai_error()))
end)
if not ok then emit({error=tostring(err)}); return end
emit({ready=true})
while true do
 local raw=req:demand(); if raw=='quit' then break end
 local ok,r=pcall(function()
  local job=json.decode(raw); local messages=job.messages; local ffi,lib=bridge.ffi,bridge.lib
  local roles=ffi.new('const char *[?]',#messages); local texts=ffi.new('const char *[?]',#messages)
  for i,m in ipairs(messages) do roles[i-1]=m.role; texts[i-1]=m.content end
  local reply=lib.ai_chat(roles,texts,#messages,job.threads,job.max_new,job.temperature)
  if reply==nil then error(ffi.string(lib.ai_error())) end
  local s=ffi.string(reply); local utf8=require('utf8'); while #s>0 and not utf8.len(s) do s=s:sub(1,-2) end
  return {reply=s}
 end)
 emit(ok and r or {error=tostring(r)})
end
