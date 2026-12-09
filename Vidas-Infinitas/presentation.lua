-- Persistent appearance and achievements, independent of the simulation's UI.
local base=require('enterprise')
local M=setmetatable({},{__index=base})
M.appearanceOptions={skin=6,hair=6,style=5,shirt=6}
M.achievements={
 {id='school',name='Diploma',description='Concluir a graduação.',check=function(s) return s.edu>=16 end},
 {id='career',name='Carreira de sucesso',description='Alcançar nível 3 na carreira.',check=function(s) return s.career.rank>=3 end},
 {id='wealth',name='Primeiro milhão',description='Patrimônio líquido de R$ 1 milhão.',check=function(s) return base.netWorth(s)>=1000000 end},
 {id='home',name='Meu lar',description='Comprar uma residência.',check=function(s) return s.economy.assets.house end},
 {id='business',name='Empreendedor',description='Abrir uma empresa.',check=function(s) return s.economy.assets.business end},
 {id='family',name='Nova geração',description='Continuar a vida como um herdeiro.',check=function(s) return s.generation>=2 end},
 {id='longevity',name='Uma longa vida',description='Completar 90 anos.',check=function(s) return s.age>=90 end},
 {id='travel',name='Novos horizontes',description='Mudar de país.',check=function(s) for _,l in ipairs(s.locationHistory) do if base.cities[l.city].country~=base.city(s).country then return true end end return false end}
}
local function appearance(n)
 if not n.appearance then
  local id=n.uid or 1
  n.appearance={skin=(id*17)%6+1,hair=(id*7+1)%6+1,style=(id*13)%5+1,shirt=(id*19+2)%6+1}
 end
 return n.appearance
end
local function init(s)
 s.achievements=s.achievements or {}
 appearance(s)
 for _,n in ipairs(s.npcs) do appearance(n) end
 return s
end
function M.refresh(s)
 init(s)
 for _,a in ipairs(M.achievements) do
  if not s.achievements[a.id] and a.check(s) then
   s.achievements[a.id]={age=s.age,generation=s.generation}
   table.insert(s.log,1,{age=s.age,text='Conquista desbloqueada: '..a.name..'.'})
   if #s.log>70 then table.remove(s.log) end
  end
 end
 return s
end
function M.new() return M.refresh(base.new()) end
function M.decode(raw) local s=base.decode(raw); return s and M.refresh(s) or nil end
function M.available(s,id,arg)
 if id~='appearance' then return base.available(s,id,arg) end
 return s.alive and not s.events.pending and type(arg)=='string' and M.appearanceOptions[arg]~=nil,'Personalização indisponível.'
end
function M.act(s,id,arg)
 if id=='appearance' then
  local ok,msg=M.available(s,id,arg); if not ok then return false,msg end
  s.appearance[arg]=s.appearance[arg]%M.appearanceOptions[arg]+1
  return true,'Aparência atualizada.'
 end
 local ok,msg=base.act(s,id,arg); if ok then M.refresh(s) end
 return ok,msg
end
function M.advance(s) local ok,msg=base.advance(s); if ok then M.refresh(s) end; return ok,msg end
function M.choose(s,i) local ok,msg=base.choose(s,i); if ok then M.refresh(s) end; return ok,msg end
function M.succeed(s,i)
 local old=s.appearance; local heir=s.npcs[i]; local nextLook=heir and heir.appearance
 local ok,msg=base.succeed(s,i)
 if ok then s.appearance=nextLook; s.npcs[i].appearance=old; M.refresh(s) end
 return ok,msg
end
function M.family(s)
 local parents,children={},{}
 local function has(list,id) for _,v in ipairs(list or {}) do if v==id then return true end end return false end
 for i,n in ipairs(s.npcs) do
  if has(s.parents,n.uid) then parents[#parents+1]={person=n,index=i} end
  if has(n.parents,s.uid) then children[#children+1]={person=n,index=i} end
 end
 return parents,children
end
return M
