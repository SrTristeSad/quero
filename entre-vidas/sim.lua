local M={}
local economy=require("economy")
local city=require("city")
local life=require("npc_life")
local health=require("health")
local legacy=require("legacy")
local social=require("social")
M.memoryKinds=social.kinds
local events=require("events")
local preferences=require("preferences")
M.preferences=preferences
M.eventSpec=events.spec;M.eventDescription=events.describe
M.estate=legacy.estate
M.npcJob=life.job;M.npcProperty=life.property;M.present=life.present
M.homes=city.homes;M.places=city.places;M.assets=city.assets;M.housingCost=city.housingCost;M.livingCost=city.cost
M.jobs=economy.jobs
M.orientations={"Heterossexual","Homossexual","Bissexual","Pansexual","Indefinida"}
local function clamp(x) return math.max(0,math.min(100,x)) end
local function pick(t) return t[math.random(#t)] end
local function log(s,msg) table.insert(s.log,1,"Semana "..s.week..": "..msg); if #s.log>60 then table.remove(s.log) end end
local personalities={"Reservado(a)","Romântico(a)","Ambicioso(a)","Sociável","Independente"}
local names={Homem={"Lucas","Bruno","Marcos","André","Caio","Pedro","Diego","Samuel"},Mulher={"Sofia","Ana","Clara","Bianca","Mariana","Isabela","Júlia","Carolina"}}
local surnames={"Silva","Costa","Lima","Almeida","Santos","Rocha","Moura","Oliveira"}
local function npc(name,gender,age,relation)
 return {name=name,gender=gender,age=age,relation=relation,orientation=pick(M.orientations),curiosity=math.random(0,100),trust=math.random(25,55),attraction=math.random(10,50),loyalty=math.random(25,95),jealousy=math.random(15,90),boundary=math.random(45,80),openness=math.random(0,100),cooldown=0,interest=false,personality=pick(personalities),familyDesire=math.random(0,100),marriageDesire=math.random(0,100)}
end
local function actor(s,i) if i==0 then return s end return s.people[i] end
local function name(s,i) return i==0 and "Você" or s.people[i].name end
local function other(r,i) if r.a==i then return r.b elseif r.b==i then return r.a end end
function M.link(s,a,b)
 for _,r in ipairs(s.links) do if other(r,a)==b then return r end end
end
function M.connections(s,i)
 local out={}; for _,r in ipairs(s.links) do if other(r,i)~=nil then out[#out+1]=r end end; return out
end
local function conflict(s,i,except)
 for _,r in ipairs(M.connections(s,i)) do if r~=except and r.agreement=="exclusive" then return true end end
 return false
end
local function add(s,a,b,kind,quality)
 assert(a~=b and actor(s,a).age>=18 and actor(s,b).age>=18 and not M.link(s,a,b))
 local r={a=a,b=b,kind=kind,quality=quality,agreement="exclusive",since=s.week,secret=conflict(s,a) or conflict(s,b)}
 table.insert(s.links,r); return r
end
local function remove(s,r)
 for i,v in ipairs(s.links) do if v==r then table.remove(s.links,i);break end end
 if r.a==0 or r.b==0 then s.people[other(r,0)].interest=false end
end
local function compatible(a,b)
 return a.orientation=="Bissexual" or a.orientation=="Pansexual" or a.orientation=="Indefinida" or (a.gender==b.gender and a.orientation=="Homossexual") or (a.gender~=b.gender and a.orientation=="Heterossexual")
end
local function bonus(a,b) return compatible(a,b) and 12 or (a.curiosity-70)*.35 end
function M.new(gender,orientation)
 local s={gender=gender,orientation=orientation,age=18,week=1,money=500,energy=3,reputation=70,log={"Sua vida adulta começa."},links={},children={},plans={},people={
 npc("Rafael","Homem",26,"Vizinho"),npc("Helena","Mulher",25,"Vizinha"),npc("Lia","Mulher",22,"Amiga"),npc("Dante","Homem",23,"Amigo")}}
 economy.init(s);city.init(s);life.ensure(s);health.ensure(s);legacy.ensure(s);social.ensure(s);preferences.ensure(s);add(s,1,2,"Casamento",75);return s
end
function M.status(s,i)
 if not actor(s,i).vitals.alive then return "Falecido(a)" end
 local out={};for _,r in ipairs(M.connections(s,i)) do if not r.secret or other(r,i)==0 or i==0 then out[#out+1]=r.kind.." com "..name(s,other(r,i))..(r.secret and " (secreto)" or "") end end
 return #out>0 and table.concat(out,", ") or "Sem vínculo conhecido"
end
local function pending(s,i)
 for _,p in ipairs(s.plans) do if p.partner==i then return true end end
 return false
end
local function meet(s,place)
 local venue=place and city.places[place]
 if place and not venue then return false,"Local inválido." end
 if venue and s.money<venue.cost then return false,"Saldo insuficiente para visitar." end
 if venue then
  local present=life.present(s,place)
  if #present>0 then
   local i=present[1]
   for _,idx in ipairs(present) do
    if s.people[idx].life.encounters<s.people[i].life.encounters then i=idx end
   end
   local n=s.people[i]
   if venue.cost>0 then economy.charge(s,"Visita: "..venue.name,venue.cost) end
   s.energy=s.energy-1;s.city.visits=s.city.visits+1;s.city.lastPlace=place
   n.life.encounters=n.life.encounters+1;n.trust=clamp(n.trust+4);social.remember(s,i,"reunion")
   log(s,"Você reencontrou "..n.name.." em "..venue.name..".")
   return true,"Você reencontrou "..n.name..".",i
  end
 end
 local active=0;for _,person in ipairs(s.people) do if person.vitals.alive then active=active+1 end end
 if active>=24 or #s.people>=120 then return false,"Limite de contatos atingido; procure um local frequentado." end
 local gender=pick({"Homem","Mulher"})
 local used={};for _,n in ipairs(s.people) do used[n.name]=true end
 local fullname
 for attempt=1,100 do
  local candidate=pick(names[gender]).." "..pick(surnames)
  if not used[candidate] then fullname=candidate;break end
 end
 fullname=fullname or ("Contato "..(#s.people+1))
 local n=npc(fullname,gender,math.random(18,55),pick({"Vizinho(a)","Colega","Conhecido(a)"}))
 n.district=venue and venue.district or city.homes[s.city.home].district
 n.place=place or 0
 if venue then
  n.relation=venue.relation; s.city.visits=s.city.visits+1;s.city.lastPlace=place
  if venue.cost>0 then economy.charge(s,"Visita: "..venue.name,venue.cost) end
 end
 s.people[#s.people+1]=n;life.init(n,#s.people);health.init(n);social.init(n);preferences.init(n,#s.people);social.remember(s,#s.people,"met");if venue then n.life.encounters=1 end;s.energy=s.energy-1
 log(s,"Você conheceu "..n.name..".")
 return true,n.name.." foi adicionado aos contatos.",#s.people
end
function M.act(s,id,i)
 if id=="inherit" then local ok,msg=legacy.successor(s,i,log);if ok then social.reset(s);preferences.init(s,0);for _,n in ipairs(s.people) do n.preferences.known=false end end;return ok,msg end
 if id=="will" then return legacy.setWill(s,i) end
 if not s.vitals.alive then return false,"Esta vida chegou ao fim." end
 if id=="discover" then return preferences.discover(s,i) end
 if id=="hobby" or id=="goal" or id=="style" or id=="initiative" then return preferences.set(s,id,i) end
 local handledSocial,socialMsg=social.act(s,id,i,log)
 if handledSocial~=nil then return handledSocial,socialMsg end
 local h,msg=health.act(s,id,log)
 if h~=nil then return h,msg end
 if id=="meet" or id=="visit" then
  if s.energy<=0 then return false,"Avance a semana." end
  if id=="visit" and not city.places[i] then return false,"Local inválido." end
  return meet(s,id=="visit" and i or nil)
 end
 local cityHandled,cityMsg=city.act(s,id,i,log)
 if cityHandled~=nil then return cityHandled,cityMsg end
 local handled,msg=economy.act(s,id,i,log)
 if handled~=nil then return handled,msg end
 local n=s.people[i]; if not n or not n.vitals.alive or n.age<18 or s.age<18 then return false,"Contato indisponível." end
 if s.legacy.kin[i] and id~="talk" then return false,"Este contato pertence à sua família." end
 local r=M.link(s,0,i)
 if id=="stop" then if not r and not n.interest then return false,"Não há romance." end;if r then remove(s,r) end;n.interest=false;social.remember(s,i,"breakup");log(s,"Você encerrou o romance com "..n.name..".");return true end
 if s.energy<=0 then return false,"Avance a semana." end
 if id=="talk" then s.vitals.charisma=clamp(s.vitals.charisma+1);n.trust=clamp(n.trust+(n.personality=="Sociável" and 13 or n.personality=="Reservado(a)" and 7 or 10));if n.cooldown==0 and not s.legacy.kin[i] then n.attraction=clamp(n.attraction+2) end;if r then r.quality=clamp(r.quality+5) end;s.energy=s.energy-1;social.remember(s,i,"talk");log(s,"Você conversou com "..n.name..".");return true end
 if id=="marry" then
  if not r or r.kind~="Namoro" then return false,"É necessário um namoro." end
  if r.secret or conflict(s,0,r) or conflict(s,i,r) then return false,"Resolva os compromissos exclusivos antes do casamento." end
  for _,a in ipairs({0,i}) do
   for _,v in ipairs(M.connections(s,a)) do if v~=r and v.kind=="Casamento" then return false,"Já existe um casamento." end end
  end
  if s.week-r.since<8 or r.quality<75 or n.trust<70 then return false,"Requer 8 semanas de namoro, qualidade 75 e confiança 70." end
  if s.money<500 then return false,"Reserve R$ 500 para a cerimônia." end
  if n.cooldown>0 then return false,"Respeite a recusa anterior." end
  s.energy=s.energy-1
  if n.marriageDesire<55 then n.cooldown=3;log(s,n.name.." não deseja casar agora.");return true end
  economy.charge(s,"Casamento",500);r.kind="Casamento";log(s,"Você e "..n.name.." se casaram.");return true
 end
 if id=="family" then
  if not r or r.secret or conflict(s,0,r) or conflict(s,i,r) or r.quality<75 or n.trust<75 then return false,"Requer vínculo estável, conhecido e sem conflito de exclusividade." end
  if n.cooldown>0 then return false,"Respeite a recusa anterior." end
  if pending(s,i) or #s.plans>0 then return false,"Já existe um planejamento em andamento." end
  if #s.children>=8 then return false,"Limite de oito filhos neste protótipo." end
  if s.money<1000 then return false,"Reserve R$ 1.000 para preparar a chegada." end
  s.energy=s.energy-1
  if n.familyDesire<60 then n.cooldown=3;log(s,n.name.." não deseja aumentar a família agora.");return true end
  economy.charge(s,"Reserva familiar",1000);s.plans[#s.plans+1]={partner=i,due=s.week+4}
  log(s,"Vocês decidiram planejar a chegada de uma criança.");return true
 end
 if id=="open" then
  if not r or r.agreement=="open" then return false,"É necessário um vínculo exclusivo." end
  s.energy=s.energy-1
  if n.openness>=65 and n.trust>=65 then r.agreement="open";log(s,"Vocês concordaram em abrir o relacionamento.") else log(s,n.name.." preferiu manter a exclusividade.") end
  return true
 end
 if id~="flirt" and id~="date" then return false,"Ação desconhecida." end
 if n.cooldown>0 then return false,"Respeite a recusa anterior." end
 if id=="date" and not n.interest and not r then return false,"É necessário interesse mútuo." end
 s.energy=s.energy-1
 local score=preferences.score(n,s,conflict(s,i,r))
 if score<n.boundary then n.cooldown=3;n.interest=false;social.remember(s,i,"refusal");log(s,n.name.." recusou a proposta.");return true end
 n.interest=true;n.attraction=clamp(n.attraction+8);n.trust=clamp(n.trust+4)
 if id=="date" then
  if r then r.quality=clamp(r.quality+10)
  else r=add(s,0,i,"Namoro",math.floor((n.trust+n.attraction)/2));end
  social.remember(s,i,"date");log(s,n.name.." aceitou um encontro."..(r.secret and " O vínculo é secreto." or ""))
 else log(s,n.name.." correspondeu ao flerte.") end
 return true
end
local function discovery(s,r)
 r.secret=false
 local conflicts={}
 for _,i in ipairs({r.a,r.b}) do
  for _,v in ipairs(M.connections(s,i)) do
   if v~=r and v.agreement=="exclusive" then conflicts[#conflicts+1]={link=v,victim=other(v,i)} end
  end
 end
 if #conflicts==0 then return end
 log(s,"O relacionamento entre "..name(s,r.a).." e "..name(s,r.b).." foi descoberto.")
 if r.a==0 or r.b==0 then s.reputation=clamp(s.reputation-12) end
 for _,c in ipairs(conflicts) do
  local v=c.link;local victim=actor(s,c.victim);local jealousy=victim.jealousy or 65
  v.quality=clamp(v.quality-20-math.floor(jealousy/3))
  if c.victim~=0 then victim.trust=clamp(victim.trust-20);if other(v,c.victim)==0 then social.publish(s,c.victim) elseif r.a==0 or r.b==0 then social.publish(s,c.victim) end end
  log(s,name(s,c.victim).." descobriu uma quebra de exclusividade.")
  if v.quality<35 then remove(s,v);log(s,"Um relacionamento terminou após a descoberta.") end
 end
end
function M.childAge(s,c) return math.floor((s.week-c.born)/52) end
function M.advance(s)
 if not s.vitals.alive then return false,"Esta vida chegou ao fim." end
 s.week=s.week+1;s.energy=3
 economy.week(s,log,city.cost(s))
 s.age=18+math.floor((s.week-s.legacy.birthWeek)/52)
 if (s.week-1)%52==0 then for _,n in ipairs(s.people) do if n.vitals.alive then n.age=n.age+1 end end end
 local function bereavement(i)
  for _,r in ipairs(M.connections(s,i)) do
   local survivor=actor(s,other(r,i))
   if survivor.vitals.alive then survivor.vitals.mood=clamp(survivor.vitals.mood-15) end
   remove(s,r)
  end
 end
 local function healthLog(msg) log(s,msg) end
 if health.tick(s,s.week,healthLog,true) then
  s.energy=0;bereavement(0)
  for i=#s.plans,1,-1 do
   economy.credit(s,"Devolução da reserva familiar",1000);table.remove(s.plans,i)
  end
  log(s,"Fim desta vida. Seu histórico e patrimônio foram preservados.")
  return true
 end
 for i,n in ipairs(s.people) do if health.tick(n,s.week,healthLog,false) then bereavement(i) end end
 for i,n in ipairs(s.people) do
  if n.vitals.alive then
   n.cooldown=math.max(0,n.cooldown-1)
   local r=M.link(s,0,i)
   local floor=r and math.floor(r.quality/2) or 15
   if n.trust>floor then n.trust=math.max(floor,n.trust-math.random(0,2)) end
  end
 end
 local snapshot={};for _,r in ipairs(s.links) do snapshot[#snapshot+1]=r end
 for _,r in ipairs(snapshot) do
  if M.link(s,r.a,r.b)==r then
   if r.secret then
    if not conflict(s,r.a,r) and not conflict(s,r.b,r) then r.secret=false
    elseif math.random()<.20 then discovery(s,r) end
   end
   if M.link(s,r.a,r.b)==r then
    if r.a~=0 and r.b~=0 and r.kind=="Namoro" and not r.secret and r.quality>=75 and s.week-r.since>=12 and not conflict(s,r.a,r) and not conflict(s,r.b,r) and actor(s,r.a).marriageDesire>=65 and actor(s,r.b).marriageDesire>=65 and math.random()<.025 then r.kind="Casamento";log(s,name(s,r.a).." e "..name(s,r.b).." se casaram.") end
    -- A strong NPC relationship is not doomed by a permanently negative drift.
    local delta=(r.a~=0 and r.b~=0) and math.random(-2,2) or math.random(-3,2)
    r.quality=clamp(r.quality+delta)
    if r.quality<20 then remove(s,r);log(s,"O vínculo entre "..name(s,r.a).." e "..name(s,r.b).." terminou.") end
   end
  end
 end
 -- Planejamento familiar: filhos ficam em uma coleção separada de contatos românticos.
 for i=#s.plans,1,-1 do
  local p=s.plans[i]
  local r=M.link(s,0,p.partner)
  if not r then
   table.remove(s.plans,i);economy.credit(s,"Devolução da reserva familiar",1000);log(s,"O planejamento familiar foi cancelado após a separação; reserva devolvida.")
  elseif s.week>=p.due then
   local gender=pick({"Homem","Mulher"})
   local child={id=#s.children+1,name=pick(names[gender]),gender=gender,born=s.week,parents={0,p.partner},care=100}
   legacy.childProfile(s,child);s.children[#s.children+1]=child;table.remove(s.plans,i);log(s,"A família cresceu: "..child.name.." chegou.")
  end
 end
 local cost=0
 for _,c in ipairs(s.children) do
  if M.childAge(s,c)<18 then
   local paid=economy.charge(s,"Cuidados: "..c.name,60);cost=cost+60
   if paid==60 then c.care=clamp(c.care+2) else c.care=clamp(c.care-5) end
  end
 end
 if cost>0 then log(s,"Despesas familiares: R$ "..cost..".") end
 -- NPCs podem formar vínculos entre si sem participação do jogador.
 for a=1,#s.people-1 do for b=a+1,#s.people do
  local x,y=s.people[a],s.people[b]
  if x.vitals.alive and y.vitals.alive and not M.link(s,a,b) and not conflict(s,a) and not conflict(s,b) and compatible(x,y) and compatible(y,x) and math.random()<.035*(1+preferences.affinity(x,y)/20) then
   add(s,a,b,"Namoro",math.random(45,75));log(s,x.name.." e "..y.name.." começaram a namorar.")
  end
 end end
 life.week(s,log)
 social.week(s,log)
 log(s,"Uma nova semana começou.")
 return true
end
return M
