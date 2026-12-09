-- Preferences are separate from declared orientation and do not grant consent.
local P={}
P.hobbies={"Música","Leitura","Esportes","Jogos","Cinema","Culinária"}
P.goals={"Sem preferência","Namoro","Casamento","Relação aberta"}
P.styles={"Carinho","Conversas","Tempo juntos","Independência"}
P.initiatives={"Alternar","Tomar iniciativa","Receber iniciativa"}
local function selectAt(list,i) return list[(i-1)%#list+1] end
function P.init(a,i)
 i=i or 0
 a.preferences={hobby=i==0 and "Música" or selectAt(P.hobbies,i),goal=i==0 and "Sem preferência" or selectAt(P.goals,i),style=i==0 and "Conversas" or selectAt(P.styles,i),initiative=i==0 and "Alternar" or selectAt(P.initiatives,i),known=i==0}
end
function P.ensure(s)
 if s.preferences==nil then P.init(s,0) end
 for i,n in ipairs(s.people) do if n.preferences==nil then P.init(n,i) end end
end
function P.contains(list,value)
 for _,v in ipairs(list) do if v==value then return true end end
 return false
end
function P.valid(p)
 return type(p)=="table" and P.contains(P.hobbies,p.hobby) and P.contains(P.goals,p.goal) and P.contains(P.styles,p.style) and P.contains(P.initiatives,p.initiative) and type(p.known)=="boolean"
end
function P.compatible(a,b)
 return a.orientation=="Bissexual" or a.orientation=="Pansexual" or a.orientation=="Indefinida" or (a.gender==b.gender and a.orientation=="Homossexual") or (a.gender~=b.gender and a.orientation=="Heterossexual")
end
function P.affinity(a,b)
 local x,y=a.preferences,b.preferences
 if not x or not y then return 0 end
 local score=0
 if x.hobby==y.hobby then score=score+4 end
 if x.style==y.style then score=score+3 end
 if x.goal==y.goal and x.goal~="Sem preferência" then score=score+3 end
 if (x.goal=="Casamento" and y.goal=="Relação aberta") or (y.goal=="Casamento" and x.goal=="Relação aberta") then score=score-4 end
 if x.initiative=="Alternar" or y.initiative=="Alternar" or x.initiative~=y.initiative then score=score+2 end
 return score
end
function P.score(n,s,conflict)
 local score=n.attraction*.55+n.trust*.45+(P.compatible(n,s) and 12 or (n.curiosity-70)*.35)+math.min(0,n.social.impression)*.15+(n.personality=="Romântico(a)" and 5 or 0)+P.affinity(n,s)
 if conflict then score=score-n.loyalty*.35 end
 return score
end
function P.set(s,field,index)
 local lists={hobby=P.hobbies,goal=P.goals,style=P.styles,initiative=P.initiatives}
 local list=lists[field]
 if not list or not list[index] then return false,"Preferência inválida." end
 s.preferences[field]=list[index];return true
end
function P.discover(s,i)
 local n=s.people[i]
 if not n or not n.vitals.alive then return false,"Contato indisponível." end
 if n.preferences.known then return false,"Você já conhece os gostos deste contato." end
 if s.energy<=0 then return false,"Avance a semana." end
 if n.trust<40 then return false,"É necessário confiança 40." end
 s.energy=s.energy-1;n.preferences.known=true
 n.trust=math.min(100,n.trust+2)
 return true,"Você conheceu melhor "..n.name.."."
end
return P
