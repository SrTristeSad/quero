local S={}
S.paths={main='save.txt',backup='save.backup.txt',stage='save.pending.txt'}
local function read(fs,path)
    local ok,value=pcall(fs.read,path)
    if ok and type(value)=='string' then return value end
end
local function decode(codec,data)
    if not data then return nil end
    local ok,value=pcall(codec.decode,data)
    if ok and type(value)=='table' then return value end
end
local function writeVerified(fs,path,data)
    local ok,result=pcall(fs.write,path,data)
    return ok and result==true and read(fs,path)==data
end
function S.exists(fs)
    for _,path in pairs(S.paths) do
        local ok,info=pcall(fs.getInfo,path)
        if ok and info then return true end
    end
    return false
end
function S.load(fs,codec)
    for _,key in ipairs({'main','backup','stage'}) do
        local data=read(fs,S.paths[key])
        local state=decode(codec,data)
        if state then return state,key end
    end
    return nil,'Nenhuma cópia válida do salvamento.'
end
function S.save(fs,codec,state)
    local ok,data=pcall(codec.encode,state)
    if not ok or type(data)~='string' or not decode(codec,data) then
        return false,'Estado inválido: salvamento anterior preservado.'
    end
    local current=read(fs,S.paths.main)
    -- Do not overwrite the only recoverable copy before it is backed up.
    if decode(codec,current) then
        if current~=data and not writeVerified(fs,S.paths.backup,current) then
            return false,'Não foi possível criar a cópia de segurança.'
        end
    elseif not decode(codec,read(fs,S.paths.backup)) then
        local previous=read(fs,S.paths.stage)
        if decode(codec,previous) and not writeVerified(fs,S.paths.backup,previous) then
            return false,'Não foi possível preservar a recuperação anterior.'
        end
    end
    if not writeVerified(fs,S.paths.stage,data) then
        return false,'Falha ao gravar a cópia temporária.'
    end
    if not writeVerified(fs,S.paths.main,data) then
        return false,'Falha ao salvar. Uma cópia de recuperação foi mantida.'
    end
    if fs.remove then pcall(fs.remove,S.paths.stage) end
    return true
end
return S
