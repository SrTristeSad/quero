-- File adapter: read/write are supplied by LÖVE or an in-memory test fixture.
local M={}
local PRIMARY='life.save'
local BACKUP='life.backup'
local function safeDecode(codec,raw)
 if type(raw)~='string' then return nil end
 local ok,value=pcall(codec.decode,raw); if ok and type(value)=='table' then return value end
end
local function read(fs,path)
 local ok,value=pcall(fs.read,path); if ok then return value end
end
local function write(fs,path,data)
 local ok,result=pcall(fs.write,path,data)
 return ok and result and read(fs,path)==data
end
function M.load(fs,codec)
 local primary=read(fs,PRIMARY); local backup=read(fs,BACKUP)
 local value=safeDecode(codec,primary); if value then return value,'primary' end
 value=safeDecode(codec,backup); if value then return value,'backup' end
 if primary~=nil or backup~=nil then return nil,'corrupt' end
 return nil,'missing'
end
function M.save(fs,codec,state)
 local ok,data=pcall(codec.encode,state)
 if not ok or not safeDecode(codec,data) then return false,'Dados inválidos: partida não gravada.' end
 local primary=read(fs,PRIMARY)
 if primary~=nil then
  if safeDecode(codec,primary) then
   if not write(fs,BACKUP,primary) then return false,'Não foi possível criar o backup.' end
  else
   -- Never overwrite a broken primary until a copy is safely preserved.
   local path='life.corrupt'; local suffix=1
   while read(fs,path)~=nil do suffix=suffix+1; path='life.corrupt.'..suffix; if suffix>100 then return false,'Limite de arquivos de recuperação.' end end
   if not write(fs,path,primary) then return false,'Não foi possível preservar a partida danificada.' end
  end
 end
 if not write(fs,PRIMARY,data) then return false,'Falha na gravação. Verifique a cópia de segurança.' end
 return true,'Partida salva.'
end
return M
