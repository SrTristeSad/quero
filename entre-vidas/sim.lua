local M={}
M.orientations={"Heterossexual","Homossexual","Bissexual","Pansexual","Indefinida"}
local function clamp(x) return math.max(0,math.min(100,x)) end
local function pick(t) return t[math.random(#t)] end
local function log(s,msg) table.insert(s.log,1,"Semana "..s.week..": "..msg); if #s.log>60 then table.remove(s.log) end end
local function npc(name,gender,age,relation,partner)
 return {name=name,gender=gender,age=age,relation=relation,partner=partner,orientation=pick(M.orientations),curiosity=math.random(0,100),trust=math.random(25,55),attraction=math.random(10,50),loyalty=math.random(25,95),jealousy=math.random(15,90),boundary=math.random(45,80),cooldown=0,romance=false}
end
function M.new(gender,orientation)
 return {gender=gender,orientation=orientation,age=18,week=1,money=500,energy=3,reputation=70,partner=0,log={"Sua vida adulta começa."},people={
 npc("Rafael","Homem",26,"Vizinho",2),npc("Helena","Mulher",25,"Vizinha",1),npc("Lia","Mulher",22,"Amiga",0),npc("Dante","Homem",23,"Amigo",0)}}
end
function M.act(s,id,i)
 if s.energy<=0 then return false,"Descanse avançando a semana." end
 if id=="work" then s.energy=s.energy-1;s.money=s.money+250;log(s,"Você recebeu R$ 250.");return true end
 local n=s.people[i]; if not n or n.age<18 or s.age<18 then return false,"Contato indisponível." end
 if id=="talk" then n.trust=clamp(n.trust+10);n.attraction=clamp(n.attraction+2);s.energy=s.energy-1;log(s,"Você conversou com "..n.name..".");return true end
 if id=="stop" then n.romance=false;if s.partner==i then s.partner=0 end;log(s,"Você encerrou o romance com "..n.name..".");return true end
 if id~="flirt" and id~="date" then return false,"Ação desconhecida." end
 if n.cooldown>0 then return false,"Respeite a recusa anterior." end
 if id=="date" and not n.romance then return false,"É necessário interesse romântico mútuo." end
 s.energy=s.energy-1
 local same=n.gender==s.gender
 local compatible=n.orientation=="Bissexual" or n.orientation=="Pansexual" or n.orientation=="Indefinida" or (same and n.orientation=="Homossexual") or (not same and n.orientation=="Heterossexual")
 local score=n.attraction*.55+n.trust*.45+(compatible and 12 or (n.curiosity-70)*.35)
 if n.partner~=0 then score=score-n.loyalty*.35 end
 if score<n.boundary then n.cooldown=3;log(s,n.name.." não tem interesse nesta proposta.");return true end
 n.romance=true;n.attraction=clamp(n.attraction+8);n.trust=clamp(n.trust+4)
 if id=="date" then
  if s.partner~=0 and s.partner~=i then log(s,"Você iniciou outro romance mantendo o anterior.") end
  if n.partner~=0 then s.reputation=clamp(s.reputation-5);log(s,"Um romance com uma pessoa comprometida pode ter consequências.") end
  s.partner=i;log(s,n.name.." aceitou um encontro.")
 else log(s,n.name.." correspondeu ao flerte.") end
 return true
end
function M.advance(s)
 s.week=s.week+1;s.energy=3
 if (s.week-1)%52==0 then s.age=s.age+1;for _,n in ipairs(s.people) do n.age=n.age+1 end end
 for _,n in ipairs(s.people) do n.cooldown=math.max(0,n.cooldown-1);n.trust=clamp(n.trust-math.random(0,2)) end
 log(s,"Uma nova semana começou.")
end
return M
