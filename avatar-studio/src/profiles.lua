-- Versioned data format; never executes saved text as Lua.
local Life=require("src.life")
local S={}
local stages={"baby","child","teen","adult","senior"}
local genes={"skin","hair","eyes","nose","mouth","build"}
local parts={"top","bottom","shoes","accessory"}
local function row(t) return table.concat(t," ") end
function S.encode(p)
 assert(Life.validate(p),"invalid person")
 local g,s=p.genes,p.style
 local lines={"AVATAR_LIFE 1",row({p.seed,p.age,p.model}),row({g.skin,g.hair,g.eyes,g.nose,g.mouth,g.build}),row({s.hair,s.dye,s.weight,s.pregnant and 1 or 0})}
 for _,stage in ipairs(stages) do
  local o=s.outfits[stage]
  if o then lines[#lines+1]=row({stage,o.top,o.bottom,o.shoes,o.accessory}) end
 end
 return table.concat(lines,"\n").."\n"
end
local function tokens(line)
 local t={}
 for v in line:gmatch("%S+") do t[#t+1]=v end
 return t
end
local function number(v)
 if not v or not v:match("^%-?%d+$") or #v>11 then return nil end
 return tonumber(v)
end
function S.decode(text)
 if type(text)~="string" or #text>4096 then return nil,"Arquivo de perfil invalido." end
 local lines={}
 for line in text:gmatch("[^\r\n]+") do lines[#lines+1]=line end
 if #lines<4 or #lines>9 or lines[1]~="AVATAR_LIFE 1" then return nil,"Versao de perfil invalida." end
 local b,g,s=tokens(lines[2]),tokens(lines[3]),tokens(lines[4])
 if #b~=3 or #g~=6 or #s~=4 or (s[4]~="0" and s[4]~="1") then return nil,"Campos invalidos." end
 local p={version=1,seed=number(b[1]),age=number(b[2]),model=b[3],genes={},style={hair=number(s[1]),dye=number(s[2]),weight=number(s[3]),pregnant=s[4]=="1",outfits={}}}
 for i,k in ipairs(genes) do p.genes[k]=number(g[i]) end
 local allowed={}
 for _,stage in ipairs(stages) do allowed[stage]=true end
 for i=5,#lines do
  local t=tokens(lines[i])
  if #t~=5 or not allowed[t[1]] or p.style.outfits[t[1]] then return nil,"Vestuario invalido." end
  local o={}
  for j,k in ipairs(parts) do o[k]=number(t[j+1]) end
  p.style.outfits[t[1]]=o
 end
 if not Life.validate(p) then return nil,"Dados de personagem invalidos." end
 return p
end
function S.save(p)
 if not Life.validate(p) then return false,"Perfil invalido." end
 if not love.filesystem.createDirectory("characters") then return false,"Nao foi possivel criar a pasta." end
 return love.filesystem.write("characters/"..p.seed..".avp",S.encode(p))
end
function S.list()
 local result={}
 if not love.filesystem.getInfo("characters","directory") then return result end
 for _,name in ipairs(love.filesystem.getDirectoryItems("characters")) do
  local n=name:match("^(%d+)%.avp$")
  if n and #n<=10 and tonumber(n)>=1 and tonumber(n)<=2147483646 then result[#result+1]=tonumber(n) end
 end
 table.sort(result)
 return result
end
function S.load(seed)
 if type(seed)~="number" or seed%1~=0 or seed<1 or seed>2147483646 then return nil,"ID invalido." end
 local data=love.filesystem.read("characters/"..seed..".avp")
 local p,err=S.decode(data)
 if p and p.seed~=seed then return nil,"ID do arquivo incorreto." end
 return p,err
end
return S
