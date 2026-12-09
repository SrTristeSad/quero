-- Data-driven interactive events. Pending decisions and delayed outcomes are saved.
local base=require('social')
local M=setmetatable({},{__index=base})
local function clamp(v) return math.max(0,math.min(100,v)) end
local function log(s,msg)
 table.insert(s.log,1,{age=s.age,text=msg})
 if #s.log>70 then table.remove(s.log) end
end
local function person(s,uid)
 for i,n in ipairs(s.npcs) do if n.uid==uid and n.alive then return n,i end end
end
local function contact(s,predicate)
 for _,n in ipairs(s.npcs) do if n.alive and predicate(n) then return n.uid end end
end
local function init(s)
 if not s.events then s.events={pending=false,history={},last={},scheduled={},resolved=0} end
 return s
end
local function change(s,k,v) s[k]=clamp(s[k]+v) end
local function relation(s,uid,bond,trust,tension)
 local n,i=person(s,uid); if not n then return end
 local r=base.relationship(s,i)
 n.bond=clamp(n.bond+bond); r.affinity=n.bond
 r.trust=clamp(r.trust+trust); r.tension=clamp(r.tension+tension)
 r.lastContact=s.social.year
end
local function defer(s,kind,uid)
 table.insert(s.events.scheduled,{kind=kind,uid=uid or 0,year=s.social.year+1,owner=s.uid})
end
local definitions={
 {id='school',title='Uma oportunidade na escola',weight=4,
  eligible=function(s) return s.age>=7 and s.age<=17 and s.edu<12 end,
  description=function() return 'A escola oferece um projeto extracurricular. Participar exige esforço, mas pode ajudar no aprendizado.' end,
  options={
   {label='Participar do projeto',hint='Inteligência +6; energia -8.',apply=function(s) change(s,'intel',6); s.wellness.energy=clamp(s.wellness.energy-8); defer(s,'school') end},
   {label='Descansar em vez disso',hint='Felicidade +4; energia +8.',apply=function(s) change(s,'happy',4); s.wellness.energy=clamp(s.wellness.energy+8) end}
  }},
 {id='course',title='Bolsa de estudos',weight=3,
  eligible=function(s) return s.age>=16 and s.edu<16 end,
  description=function() return 'Uma instituição oferece uma bolsa parcial para um curso de tecnologia.' end,
  options={
   {label='Aceitar a bolsa (R$ 200)',hint='Tecnologia +15; energia -5.',cost=200,apply=function(s) s.career.skills.technology=clamp(s.career.skills.technology+15); s.wellness.energy=clamp(s.wellness.energy-5) end},
   {label='Recusar a proposta',hint='Nenhum custo.',apply=function() end}
  }},
 {id='job_offer',title='Uma proposta profissional',weight=3,
  eligible=function(s) return s.age>=18 and s.job>0 and not s.economy.retired end,
  description=function() return 'Seu empregador oferece uma missão exigente, com um bônus e uma avaliação no próximo ano.' end,
  options={
   {label='Aceitar a missão',hint='R$ 1.200; estresse +15; avaliação futura.',apply=function(s) s.money=s.money+1200; s.wellness.stress=clamp(s.wellness.stress+15); defer(s,'work') end},
   {label='Preservar meu tempo livre',hint='Felicidade +5.',apply=function(s) change(s,'happy',5) end}
  }},
 {id='family_help',title='Um familiar precisa de ajuda',weight=4,
  eligible=function(s) return s.age>=18 and contact(s,function(n) return n.relation=='Mãe' or n.relation=='Pai' or n.relation=='Pai/Mãe' or n.relation=='Filho(a)' or n.relation=='Familiar' end) end,
  description=function(s,e) local n=person(s,e.target); return (n and n.name or 'Um familiar')..' está com dificuldades financeiras e pediu ajuda.' end,
  options={
   {label='Ajudar com R$ 800',hint='Fortalece a confiança e a afinidade.',cost=800,target=true,apply=function(s,e) local n=person(s,e.target); n.money=n.money+800; relation(s,e.target,12,15,-5); defer(s,'gratitude',e.target) end},
   {label='Oferecer apoio sem dinheiro',hint='Afinidade +4; confiança +3.',target=true,apply=function(s,e) relation(s,e.target,4,3,0) end},
   {label='Recusar o pedido',hint='Afinidade -5; tensão +8.',apply=function(s,e) relation(s,e.target,-5,-3,8) end}
  }},
 {id='couple',title='Uma conversa difícil',weight=4,
  eligible=function(s) local n=s.npcs[s.partner]; return s.age>=18 and n and n.alive and n.uid or false end,
  description=function(s,e) local n=person(s,e.target); return (n and n.name or 'Seu parceiro')..' sente que vocês precisam conversar sobre o futuro da relação.' end,
  options={
   {label='Ouvir e conversar',hint='Confiança +12; tensão -15.',target=true,apply=function(s,e) relation(s,e.target,8,12,-15) end},
   {label='Planejar um passeio (R$ 150)',hint='Afinidade +10; felicidade +6.',cost=150,target=true,apply=function(s,e) relation(s,e.target,10,5,-8); change(s,'happy',6) end},
   {label='Adiar a conversa',hint='Tensão +12; possível consequência futura.',apply=function(s,e) relation(s,e.target,-4,-5,12); defer(s,'couple',e.target) end}
  }},
 {id='repair',title='Uma despesa inesperada',weight=2,
  eligible=function(s) return s.age>=18 and (s.economy.assets.house or s.economy.assets.car) end,
  description=function() return 'Um bem precisa de manutenção extraordinária. Adiar o conserto pode aumentar a despesa.' end,
  options={
   {label='Consertar agora (R$ 600)',hint='Paga a manutenção extraordinária.',cost=600,apply=function() end},
   {label='Adiar o conserto',hint='Pode custar mais no próximo ano.',apply=function(s) defer(s,'repair') end}
  }},
 {id='friend',title='Um convite de amizade',weight=4,
  eligible=function(s) return contact(s,function(n) return n.relation=='Amizade' and n.age>=6 end) end,
  description=function(s,e) local n=person(s,e.target); return (n and n.name or 'Uma amizade')..' convidou você para passar um tempo juntos.' end,
  options={
   {label='Aceitar o convite',hint='Afinidade e confiança aumentam.',target=true,apply=function(s,e) relation(s,e.target,10,8,-4); change(s,'happy',5) end},
   {label='Recusar educadamente',hint='Sem custo ou penalidade.',apply=function() end}
  }},
 {id='rest',title='Tempo para você',weight=2,
  eligible=function(s) return s.wellness.stress>=35 or s.wellness.energy<55 end,
  description=function() return 'Você percebe que precisa de uma pausa para reorganizar a rotina.' end,
  options={
   {label='Reservar tempo para descansar',hint='Energia +15; estresse -15.',apply=function(s) s.wellness.energy=clamp(s.wellness.energy+15); s.wellness.stress=clamp(s.wellness.stress-15) end},
   {label='Manter o ritmo',hint='Estresse +5.',apply=function(s) s.wellness.stress=clamp(s.wellness.stress+5) end}
  }}
}
local byId={}
for _,d in ipairs(definitions) do byId[d.id]=d end
function M.new() return init(base.new()) end
function M.decode(raw)
 local s=base.decode(raw); if not s then return nil end
 init(s)
 local e=s.events
 if type(e)~='table' or type(e.history)~='table' or type(e.last)~='table' or type(e.scheduled)~='table' or type(e.resolved)~='number' then return nil end
 if e.pending~=false then
  if type(e.pending)~='table' or not byId[e.pending.id] or type(e.pending.target)~='number' or not s.alive then return nil end
 end
 return s
end
function M.pending(s)
 local e=s.events.pending; if not e then return nil end
 local d=byId[e.id]; if not d then return nil end
 local options={}
 for i,o in ipairs(d.options) do
  options[i]={label=o.label,hint=o.hint,enabled=(not o.cost or s.money>=o.cost) and (not o.target or person(s,e.target)~=nil)}
 end
 return {id=e.id,title=d.title,description=d.description(s,e),options=options}
end
function M.available(s,id,arg)
 if s.events.pending then return false,'Resolva o acontecimento antes de continuar.' end
 return base.available(s,id,arg)
end
function M.act(s,id,arg)
 local ok,msg=M.available(s,id,arg); if not ok then return ok,msg end
 return base.act(s,id,arg)
end
function M.choose(s,index)
 if not s.alive then return false,'Esta vida terminou.' end
 local e=s.events.pending; local d=e and byId[e.id]; local o=d and d.options[index]
 if not o then return false,'Escolha inválida.' end
 if o.cost and s.money<o.cost then return false,'Saldo insuficiente.' end
 if o.target and not person(s,e.target) then return false,'Pessoa indisponível.' end
 s.money=s.money-(o.cost or 0); o.apply(s,e)
 s.events.pending=false; s.events.resolved=s.events.resolved+1
 table.insert(s.events.history,1,{id=e.id,choice=o.label,age=s.age,year=s.social.year,owner=s.uid})
 if #s.events.history>40 then table.remove(s.events.history) end
 log(s,d.title..': '..o.label..'.')
 return true,'Decisão registrada.'
end
local function consequences(s)
 local list=s.events.scheduled
 for i=#list,1,-1 do
  local e=list[i]
  if e.year<=s.social.year then
   if e.owner==s.uid then
    if e.kind=='school' then change(s,'intel',3); log(s,'O projeto escolar rendeu novos aprendizados.')
    elseif e.kind=='work' then
     if s.job>0 then s.career.performance=clamp(s.career.performance+12); log(s,'A missão profissional melhorou sua avaliação.') end
    elseif e.kind=='gratitude' then
     if person(s,e.uid) then relation(s,e.uid,5,5,0); log(s,'Seu familiar agradeceu pela ajuda.') end
    elseif e.kind=='couple' then
     local n=person(s,e.uid)
     if n and s.mate==e.uid then relation(s,e.uid,-5,-5,8); log(s,'A conversa adiada ainda afeta sua relação.') end
    elseif e.kind=='repair' then
     local cost=math.min(s.money,900); s.money=s.money-cost; s.economy.debt=s.economy.debt+900-cost
     log(s,'O reparo adiado custou R$ 900.')
    end
   end
   table.remove(list,i)
  end
 end
end
local function generate(s)
 local candidates,total={},0
 for _,d in ipairs(definitions) do
  local target=d.eligible(s); local last=s.events.last[d.id]
  if target and (not last or s.social.year-last>=3) then
   total=total+d.weight; candidates[#candidates+1]={d=d,target=type(target)=='number' and target or 0,limit=total}
  end
 end
 if total==0 then return end
 local roll=math.random(total)
 for _,c in ipairs(candidates) do if roll<=c.limit then
  s.events.pending={id=c.d.id,target=c.target}; s.events.last[c.d.id]=s.social.year
  log(s,'Uma decisão aguarda você: '..c.d.title..'.'); return
 end end
end
function M.advance(s)
 if s.events.pending then return false,'Resolva o acontecimento antes de avançar.' end
 local ok,msg=base.advance(s); if not ok then return ok,msg end
 if s.alive then consequences(s); if math.random(100)<=55 then generate(s) end end
 return true
end
function M.succeed(s,index)
 local ok,msg=base.succeed(s,index); if not ok then return ok,msg end
 s.events.pending=false; s.events.scheduled={}; s.events.last={}
 return true,msg
end
return M
