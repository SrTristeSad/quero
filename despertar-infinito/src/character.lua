-- Character creation and bounded life journal, independent of LÖVE.
local M={limit=150}
M.genders={"Masculino","Feminino","Nao binario"}
M.preferences={"Todos","Masculino","Feminino","Nao binario","Nenhum"}
function M.draft()
 return {name="",gender=M.genders[1],preference=M.preferences[1],cityId=1,interest1=1,interest2=2}
end
function M.cycle(list,value,delta)
 local index=1
 for i,v in ipairs(list) do if v==value then index=i;break end end
 return list[(index-1+(delta or 1))%#list+1]
end
function M.validate(d,interests)
 if type(d.name)~="string" or #d.name>72 or d.name:match("[%c]") then return nil,"Nome invalido." end
 local name=d.name:match("^%s*(.-)%s*$")
 if #name==0 then return nil,"Digite um nome." end
 local function contains(list,v) for _,item in ipairs(list) do if item==v then return true end end end
 if not contains(M.genders,d.gender) or not contains(M.preferences,d.preference) then return nil,"Perfil invalido." end
 if not ({[1]=true,[2]=true,[3]=true})[d.cityId] then return nil,"Cidade invalida." end
 if not interests[d.interest1] or not interests[d.interest2] or d.interest1==d.interest2 then return nil,"Escolha dois interesses diferentes." end
 return {name=name,gender=d.gender,preference=d.preference,cityId=d.cityId,interests={interests[d.interest1],interests[d.interest2]}}
end
function M.record(journal,month,name,kind,text)
 if type(text)~="string" or text=="" then return false end
 local last=journal[#journal]
 if last and last.month==month and last.name==name and last.kind==kind and last.text==text then return false end
 journal[#journal+1]={month=month,name=name,kind=kind,text=text}
 if #journal>M.limit then table.remove(journal,1) end
 return true
end
return M
