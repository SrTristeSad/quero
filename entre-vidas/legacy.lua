-- Fictional succession rules, not a legal inheritance simulator.
local L={}
local E=require("economy")
local C=require("city")
local H=require("health")
local function clamp(n) return math.max(0,math.min(100,n)) end
function L.childProfile(s,c)
 if c.profile then return end
 local parent=s.people[c.parents[2]]
 local a,b=s.vitals,parent and parent.vitals or s.vitals
 c.profile={}
 for _,k in ipairs({"fitness","intellect","charisma"}) do
  c.profile[k]=clamp(math.floor((a[k]+b[k])/4+25+(c.care-70)/5))
 end
end
function L.ensure(s)
 if s.legacy==nil then s.legacy={generation=1,name="Personagem inicial",will=0,history={},kin={},birthWeek=s.week-(s.age-18)*52-((s.week-1)%52)} end
 for _,c in ipairs(s.children) do L.childProfile(s,c) end
end
function L.age(s,c) return math.floor((s.week-c.born)/52) end
function L.setWill(s,id)
 if not s.vitals.alive then return false,"Esta vida terminou." end
 if id~=0 and not s.children[id] then return false,"Herdeiro inválido." end
 s.legacy.will=id
 return true,id==0 and "Divisão igual entre filhos." or "Testamento atualizado: "..s.children[id].name.."."
end
function L.estate(s)
 local gross=s.money+C.assets(s)
 local net=math.max(0,gross-s.finance.debt)
 local count=#s.children
 local shares={}
 if count==0 then return net,shares end
 local designated=s.legacy.will
 local reserved=designated>0 and math.floor(net/2) or 0
 local equal=math.floor((net-reserved)/count)
 local remainder=net-reserved-equal*count
 for i=1,count do shares[i]=equal+(i<=remainder and 1 or 0)+(i==designated and reserved or 0) end
 return net,shares
end
function L.successor(s,id,log)
 if s.vitals.alive then return false,"A sucessão só ocorre após o fim da vida." end
 local c=s.children[id]
 if not c or L.age(s,c)<18 then return false,"Escolha um descendente adulto." end
 if #s.legacy.history>=50 then return false,"Limite de 50 gerações arquivadas." end
 local net,shares=L.estate(s)
 local archive={name=s.legacy.name,age=s.age,week=s.week,net=net,children={},heir=id}
 for i,child in ipairs(s.children) do
  archive.children[i]={name=child.name,age=L.age(s,child),share=shares[i],parent=child.parents[2]}
 end
 table.insert(s.legacy.history,archive)
 -- Keep the same world, time, NPC identities and NPC-to-NPC links.
 -- Prior co-parents are marked as family, never romantic targets for the new player.
 for _,child in ipairs(s.children) do s.legacy.kin[child.parents[2]]=true end
 for _,n in ipairs(s.people) do n.interest=false;n.trust=40;n.attraction=25;n.cooldown=0 end
 for i=#s.links,1,-1 do local r=s.links[i];if r.a==0 or r.b==0 then table.remove(s.links,i) end end
 s.legacy.generation=s.legacy.generation+1;s.legacy.name=c.name;s.legacy.will=0;s.legacy.birthWeek=c.born+18*52
 s.age=L.age(s,c);s.gender=c.gender;s.orientation="Indefinida"
 s.children={};s.plans={};s.energy=3;s.reputation=70;s.money=shares[id]
 E.init(s);C.resetPlayer(s)
 H.init(s);s.vitals.fitness=c.profile.fitness;s.vitals.intellect=c.profile.intellect;s.vitals.charisma=c.profile.charisma
 log(s,"Geração "..s.legacy.generation..": "..c.name.." assumiu a história com R$ "..s.money.." de herança.")
 return true
end
return L
