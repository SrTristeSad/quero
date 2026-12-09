-- Adult social situations, non-graphic and choice-based.
local T={}
local E=require("economy")
local function clamp(v) return math.max(0,math.min(100,v)) end
T.types={
 gathering={title="Encontro entre amigos",cost=30,accept="Participar",decline="Recusar"},
 dinner={title="Jantar a dois",cost=65,accept="Aceitar jantar",decline="Recusar"},
 party={title="Festa na vizinhança",cost=45,accept="Ir à festa",decline="Ficar em casa"},
 reconcile={title="Conversa sobre a relação",cost=0,accept="Conversar",decline="Adiar"},
 invitation={title="Convite romântico",cost=25,accept="Aceitar convite",decline="Recusar"}
}
local function romantic(k) return k=="dinner" or k=="invitation" end
function T.kind(e) return e.kind or "gathering" end
function T.spec(e) return T.types[T.kind(e)] end
local function other(r,i) if r.a==i then return r.b elseif r.b==i then return r.a end end
local function link(s,i)
 for _,r in ipairs(s.links) do if other(r,0)==i then return r end end
end
local function exclusive(s,i,except)
 for _,r in ipairs(s.links) do if r~=except and other(r,i)~=nil and r.agreement=="exclusive" then return true end end
 return false
end
local function interested(s,i)
 local n=s.people[i]
 if not n or not n.vitals.alive or not s.vitals.alive or n.age<18 or s.age<18 or s.legacy.kin[i] or n.cooldown>0 then return false end
 local r=link(s,i)
 if r then return r.quality>=40 end
 local same=n.gender==s.gender
 local compatible=n.orientation=="Bissexual" or n.orientation=="Pansexual" or n.orientation=="Indefinida" or (same and n.orientation=="Homossexual") or (not same and n.orientation=="Heterossexual")
 if not compatible and n.curiosity<80 then return false end
 local score=n.attraction*.55+n.trust*.45+(compatible and 12 or (n.curiosity-70)*.35)+math.min(0,n.social.impression)*.15
 if exclusive(s,i) then score=score-n.loyalty*.35 end
 return n.attraction>=55 and n.trust>=55 and score>=n.boundary
end
function T.available(s,i,kind)
 local n=s.people[i]
 if not n or not n.vitals.alive then return false end
 if romantic(kind) then return interested(s,i) end
 if kind=="reconcile" then local r=link(s,i);return r~=nil and r.quality<65 end
 return n.trust>=45
end
function T.generate(s)
 local candidates={}
 for i,n in ipairs(s.people) do
  if n.vitals.alive then
   for _,kind in ipairs({"gathering","dinner","party","reconcile","invitation"}) do
    if T.available(s,i,kind) then candidates[#candidates+1]={host=i,kind=kind} end
   end
  end
 end
 if #candidates==0 then return nil end
 local e=candidates[math.random(#candidates)]
 e.cost=T.types[e.kind].cost;e.expires=s.week+2
 return e
end
function T.describe(s,e)
 local n=s.people[e.host]
 local k=T.kind(e)
 if k=="reconcile" then return n.name.." quer conversar sobre o futuro da relação." end
 if romantic(k) then
  local warning=(exclusive(s,0,link(s,e.host)) or exclusive(s,e.host,link(s,e.host))) and " Existem compromissos exclusivos; um romance pode gerar conflito." or ""
  return n.name.." demonstrou interesse em passar um tempo a dois."..warning
 end
 if k=="party" then return n.name.." convidou você para uma festa na vizinhança." end
 return n.name.." quer reunir os amigos."
end
function T.resolve(s,e,log,remember)
 local k=T.kind(e);local n=s.people[e.host]
 if not T.available(s,e.host,k) then return false,"As circunstâncias mudaram; o convite não está mais disponível." end
 if s.energy<=0 or s.money<e.cost then return false,"Você precisa de uma ação e R$ "..e.cost.."." end
 if e.cost>0 then E.charge(s,T.types[k].title,e.cost) end
 s.energy=s.energy-1
 local r=link(s,e.host)
 if romantic(k) then
  n.interest=true;n.attraction=clamp(n.attraction+6);n.trust=clamp(n.trust+4)
  if r then r.quality=clamp(r.quality+8) end
  s.vitals.mood=clamp(s.vitals.mood+8);remember(s,e.host,"date")
  log(s,"Você aceitou um convite romântico de "..n.name..".")
 elseif k=="reconcile" then
  r.quality=clamp(r.quality+12);n.trust=clamp(n.trust+5)
  remember(s,e.host,"reconcile");log(s,"Você e "..n.name.." conversaram sobre a relação.")
 else
  n.trust=clamp(n.trust+5);s.vitals.mood=clamp(s.vitals.mood+6)
  remember(s,e.host,"party")
  if k=="party" then
   for i,p in ipairs(s.people) do
    if i~=e.host and p.vitals.alive and p.district==n.district then
     p.trust=clamp(p.trust+2);remember(s,i,"party")
    end
   end
  end
  log(s,"Você participou de "..T.types[k].title.." com "..n.name..".")
 end
 return true
end
return T
