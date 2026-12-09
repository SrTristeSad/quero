-- Contextual stories. Pending events contain only serializable data.
local P=require("src.progression")
local S=require("src.social")
local Rep=require("src.reputation")
local M={chance=45,cooldown=6}
function M.new() return {nextId=1,last={},pending=nil,resolved=0} end
local function option(label,effect) return {label=label,effect=effect or {}} end
local function story(kind,title,body,choices)
 return {kind=kind,title=title,body=body,choices=choices}
end
local function localFriend(p,npcs)
 for _,n in ipairs(npcs) do
  if not n.dead and n.cityId==p.cityId then
   local r=p.relations and p.relations[n.socialId]
   if r and r.affinity>=25 then return n end
  end
 end
end
function M.candidates(p,npcs,city,world)
 local out={}
 local function add(e) out[#out+1]=e end
 add(story("overtime","Uma oferta de trabalho","Seu empregador precisa de ajuda extra neste mes.",
  {option("Aceitar o servico: +35 cr e 1 experiencia",{money=35,career=1}),option("Recusar e preservar seu tempo")}))
 if not p.awakened then
  add(story("civil","Futuro incerto","A associacao oferece uma palestra sobre despertados. Voce pode estudar ou fazer um trabalho temporario.",
   {option("Estudar: +1 experiencia profissional",{career=1}),option("Trabalho temporario: +25 cr",{money=25}),option("Nao participar")}))
 else
  add(story("mentor","Um mentor experiente","Um cacador veterano oferece treinamento particular.",
   {option("Treinar com o mentor: -30 cr, +30 XP",{money=-30,xp=30}),option("Treinar sozinho: +8 XP",{xp=8}),option("Recusar")}))
 end
 if city.condition<85 then
  add(story("rebuild","A cidade precisa de ajuda","A infraestrutura foi danificada. Equipes de reconstrucao pedem apoio.",
   {option("Voluntariado: +5 infraestrutura",{condition=5}),option("Trabalho remunerado: +40 cr, +2 infraestrutura",{money=40,condition=2}),option("Nao participar")}))
 end
 if (p.debt or 0)>0 then
  add(story("debt","Contas atrasadas","Um mutirao financeiro oferece renegociacao das despesas.",
   {option("Regularizar parte da divida: -20 cr, ate -35 de divida",{money=-20,debt=-35,requiresDebt=20}),option("Solicitar orientacao: +1 experiencia",{career=1}),option("Adiar")}))
 end
 if #(p.childIds or {})>0 then
  add(story("family","Tempo em familia","Seus familiares convidam voce para um encontro.",
   {option("Organizar um encontro: -20 cr, +6 afinidade com filhos adultos locais",{money=-20,family=6}),option("Enviar uma mensagem: +2 afinidade com filhos adultos locais",{family=2}),option("Recusar")}))
 end
 local friend=localFriend(p,npcs)
 if friend then
  local e=story("friend","Um pedido de ajuda",friend.name.." esta passando por dificuldades e pediu apoio.",
   {option("Ajudar financeiramente: transferir 25 cr, +12 confianca",{money=-25,transfer=25,affinity=8,trust=12}),option("Conversar: +3 confianca",{affinity=3,trust=3}),option("Ignorar: -5 afinidade",{affinity=-5,trust=-3})})
  e.targetId=friend.socialId;add(e)
 end
 for _,d in ipairs(world.open) do
  if d.cityId==p.cityId then
   add(story("portal","Alerta nas proximidades","Um portal rank "..d.rank.." foi identificado na cidade. A associacao solicita informacoes.",
    {option("Auxiliar a equipe de informacoes: +25 cr",{money=25}),option("Acompanhar o alerta sem se envolver")}))
   break
  end
 end
 if p.businesses and p.businesses[p.cityId] then
  add(story("business","Oportunidade comercial","Um fornecedor oferece um lote com potencial de revenda.",
   {option("Investir 60 cr: retorno de 20 a 110 cr",{money=-60,randomMin=20,randomMax=110}),option("Negociar com cautela: +15 cr",{money=15}),option("Recusar")}))
 end
 return out
end
function M.offer(state,p,npcs,city,world,rng)
 if state.pending or p.dead or p.fatalCause then return nil end
 rng=rng or math.random
 if rng(1,100)>M.chance then return nil end
 local available={}
 for _,e in ipairs(M.candidates(p,npcs,city,world)) do
  if world.month-(state.last[e.kind] or -100)>=M.cooldown then available[#available+1]=e end
 end
 if #available==0 then return nil end
 local e=available[rng(1,#available)]
 e.id=state.nextId;e.month=world.month;e.playerId=p.socialId;e.cityId=p.cityId
 state.nextId=state.nextId+1;state.pending=e
 return e
end
local function find(npcs,id)
 for _,p in ipairs(npcs) do if p.socialId==id and not p.dead and not p.fatalCause then return p end end
end
function M.resolve(state,p,npcs,city,index,rng)
 local e=state.pending
 local choice=e and e.choices[index]
 if not choice or p.dead or e.playerId~=p.socialId or e.cityId~=p.cityId then return false,"Evento indisponivel." end
 local f=choice.effect
 if p.money+(f.money or 0)<0 then return false,"Creditos insuficientes. Escolha outra opcao." end
 if f.requiresDebt and (p.debt or 0)<f.requiresDebt then return false,"Divida insuficiente para esta proposta." end
 local target=e.targetId and find(npcs,e.targetId)
 if e.targetId and not target then return false,"Pessoa indisponivel." end
 rng=rng or math.random
 local money=f.money or 0
 if f.randomMin then money=money+rng(f.randomMin,f.randomMax) end
 p.money=p.money+money
 if f.transfer then target.money=target.money+f.transfer end
 if f.career then p.careerXP=(p.careerXP or 0)+f.career end
 if f.xp then P.gain(p,f.xp) end
 if f.debt then p.debt=math.max(0,(p.debt or 0)+f.debt) end
 if f.condition then city.condition=math.min(100,city.condition+f.condition);Rep.change(p,city.id,2,f.condition) end
 if target then
  S.record(p,target,"evento_"..e.kind,e.month,f.affinity or 0,f.trust or 0,0)
  S.record(target,p,"evento_"..e.kind,e.month,f.affinity or 0,f.trust or 0,0)
 end
 if f.family then
  for _,id in ipairs(p.childIds or {}) do
   local child=find(npcs,id)
   if child and child.cityId==p.cityId then
    S.record(p,child,"evento_familia",e.month,f.family,0,0)
    S.record(child,p,"evento_familia",e.month,f.family,0,0)
   end
  end
 end
 state.last[e.kind]=e.month;state.pending=nil;state.resolved=state.resolved+1
 local result=e.title..": "..choice.label
 if f.randomMin then result=result.." | Saldo da operacao: "..money.." cr." end
 return true,result
end
return M
