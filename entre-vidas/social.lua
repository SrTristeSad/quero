-- Social memory belongs to the current player generation.
local S={}
local E=require("economy")
local function clamp(x) return math.max(0,math.min(100,x)) end
S.kinds={
 met={label="Primeiro encontro",weight=1},
 talk={label="Boa conversa",weight=1},
 reunion={label="Reencontro",weight=2},
 date={label="Encontro romântico",weight=3},
 refusal={label="Proposta recusada",weight=0},
 breakup={label="Separação",weight=-8},
 betrayal={label="Quebra de exclusividade",weight=-18},
 rumor={label="Ouviu falar de uma traição",weight=-5},
 help={label="Recebeu ajuda",weight=12},
 apology={label="Pedido de desculpas",weight=4},
 party={label="Encontro social",weight=3}
}
function S.init(n) n.social={memories={},impression=0,apologyWeek=0} end
function S.ensure(s)
 if s.social==nil then s.social={rumors={},event=false,nextId=1} end
 for _,n in ipairs(s.people) do if n.social==nil then S.init(n) end end
end
function S.reset(s)
 s.social={rumors={},event=false,nextId=1}
 for _,n in ipairs(s.people) do S.init(n) end
end
function S.remember(s,i,kind)
 local n=s.people[i];local info=S.kinds[kind]
 if not n or not n.vitals.alive or not info then return end
 local m=n.social
 local last=m.memories[1]
 if last and last.week==s.week and last.kind==kind then return end
 table.insert(m.memories,1,{week=s.week,kind=kind})
 if #m.memories>16 then table.remove(m.memories) end
 m.impression=math.max(-100,math.min(100,m.impression+info.weight))
end
function S.publish(s,source)
 local n=s.people[source]
 if not n or not n.vitals.alive then return end
 local a=s.social
 if #a.rumors>=12 then table.remove(a.rumors,1) end
 local r={id=a.nextId,week=s.week,source=source,heard={[source]=true}}
 a.nextId=a.nextId+1;a.rumors[#a.rumors+1]=r
 S.remember(s,source,"betrayal")
end
function S.act(s,id,i,log)
 if id~="help" and id~="apologize" and id~="event_accept" and id~="event_decline" then return nil end
 if id=="event_accept" or id=="event_decline" then
  local e=s.social.event
  if not e then return false,"Nenhum convite disponível." end
  local n=s.people[e.host]
  if id=="event_decline" then s.social.event=false;log(s,"Você recusou o convite sem penalidade.");return true end
  if not n.vitals.alive then return false,"Convite indisponível." end
  if s.energy<=0 or s.money<e.cost then return false,"Você precisa de uma ação e R$ "..e.cost.."." end
  E.charge(s,"Encontro social",e.cost);s.energy=s.energy-1
  s.vitals.mood=clamp(s.vitals.mood+6);n.trust=clamp(n.trust+5)
  S.remember(s,e.host,"party");s.social.event=false
  log(s,"Você participou de um encontro social com "..n.name..".");return true
 end
 local n=s.people[i]
 if not n or not n.vitals.alive then return false,"Contato indisponível." end
 if s.energy<=0 then return false,"Avance a semana." end
 if id=="help" then
  if n.life.debt<=0 then return false,"Este contato não precisa de ajuda financeira agora." end
  local amount=math.min(100,n.life.debt)
  if s.money<amount then return false,"Saldo insuficiente." end
  E.charge(s,"Ajuda a "..n.name,amount);n.life.debt=n.life.debt-amount
  n.trust=clamp(n.trust+6);S.remember(s,i,"help")
  log(s,"Você ajudou "..n.name.." com R$ "..amount..".")
 else
  if n.social.impression>=0 then return false,"Não há ressentimento registrado." end
  if n.social.apologyWeek>0 and s.week-n.social.apologyWeek<4 then return false,"Dê tempo à outra pessoa." end
  n.social.apologyWeek=s.week
  S.remember(s,i,"apology")
  n.trust=clamp(n.trust+2);log(s,"Você pediu desculpas a "..n.name..".")
 end
 s.energy=s.energy-1;return true
end
function S.week(s,log)
 local a=s.social
 for i=#a.rumors,1,-1 do
  local r=a.rumors[i]
  if s.week-r.week>12 then table.remove(a.rumors,i)
  else
   local candidate
   for j,n in ipairs(s.people) do
    if n.vitals.alive and not r.heard[j] then
     for k in pairs(r.heard) do
      local from=s.people[k]
      if from.vitals.alive and (from.district==n.district or from.life.routine==n.life.routine) then candidate=j;break end
     end
    end
    if candidate then break end
   end
   if candidate and math.random()<.35 then
    r.heard[candidate]=true
    local n=s.people[candidate];n.trust=clamp(n.trust-3)
    S.remember(s,candidate,"rumor")
    log(s,n.name.." ouviu um rumor sobre sua reputação.")
   end
  end
 end
 if a.event and (s.week>a.event.expires or not s.people[a.event.host].vitals.alive) then a.event=false end
 if not a.event and math.random()<.15 then
  local hosts={}
  for i,n in ipairs(s.people) do if n.vitals.alive and n.trust>=45 then hosts[#hosts+1]=i end end
  if #hosts>0 then
   local i=hosts[math.random(#hosts)]
   a.event={host=i,cost=30,expires=s.week+2}
   log(s,s.people[i].name.." convidou você para um encontro social.")
  end
 end
end
return S
