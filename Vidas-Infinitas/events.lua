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
local function follow(s,id,years,uid)
 table.insert(s.events.scheduled,{kind='story',id=id,uid=uid or 0,year=s.social.year+years,owner=s.uid})
end
local function skill(s,k,delta)
 local c=s.career.skills; c[k]=clamp(c[k]+delta)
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
-- Stage-specific events and branching stories. Follow-ups are never drawn randomly.
local stories={
 {id='school_team',title='A feira de ciências',weight=5,
  eligible=function(s) return s.age>=7 and s.age<=12 end,
  description=function() return 'Sua turma vai montar um projeto para a feira de ciências. Você pode liderar a equipe ou apoiar seus colegas.' end,
  options={
   {label='Liderar a equipe',hint='Comunicação +8; energia -8; nova oportunidade em 2 anos.',apply=function(s) skill(s,'communication',8); s.wellness.energy=clamp(s.wellness.energy-8); follow(s,'team_final',2) end},
   {label='Ajudar nos bastidores',hint='Ciências +8; felicidade +3.',apply=function(s) skill(s,'science',8); change(s,'happy',3) end},
   {label='Não participar',hint='Sem penalidade.',apply=function() end}
  }},
 {id='team_final',title='O convite da antiga equipe',weight=0,
  eligible=function() return false end,
  description=function() return 'Os colegas da feira de ciências convidaram você para representar a escola em outra apresentação.' end,
  options={
   {label='Apresentar o trabalho',hint='Comunicação +12; inteligência +4.',apply=function(s) skill(s,'communication',12); change(s,'intel',4) end},
   {label='Preparar a apresentação dos colegas',hint='Ciências +12; felicidade +4.',apply=function(s) skill(s,'science',12); change(s,'happy',4) end},
   {label='Recusar desta vez',hint='Sem penalidade.',apply=function() end}
  }},
 {id='teen_project',title='Um projeto independente',weight=5,
  eligible=function(s) return s.age>=13 and s.age<=17 end,
  description=function() return 'Você tem uma ideia de jogo, quadrinho ou pequena invenção. Desenvolvê-la exige dedicação, mas pode abrir portas.' end,
  options={
   {label='Investir tempo no projeto',hint='Arte +10; energia -10; retorno em 2 anos.',apply=function(s) skill(s,'creative',10); s.wellness.energy=clamp(s.wellness.energy-10); follow(s,'project_result',2) end},
   {label='Aprender novas técnicas',hint='Tecnologia +8; inteligência +3.',apply=function(s) skill(s,'technology',8); change(s,'intel',3) end},
   {label='Deixar a ideia para depois',hint='Sem penalidade.',apply=function() end}
  }},
 {id='project_result',title='Seu projeto chamou atenção',weight=0,
  eligible=function() return false end,
  description=function() return 'Alguém conheceu seu antigo projeto e gostaria de colaborar. Você decide o que fazer com a oportunidade.' end,
  options={
   {label='Continuar como autor independente',hint='Arte +15; felicidade +6.',apply=function(s) skill(s,'creative',15); change(s,'happy',6) end},
   {label='Aceitar a colaboração',hint='R$ 400; negócios +8; comunicação +5.',apply=function(s) s.money=s.money+400; skill(s,'business',8); skill(s,'communication',5) end},
   {label='Encerrar o projeto',hint='Energia +10.',apply=function(s) s.wellness.energy=clamp(s.wellness.energy+10) end}
  }},
 {id='peer_conflict',title='Uma amizade sob pressão',weight=4,
  eligible=function(s) return s.age>=12 and s.age<=17 and contact(s,function(n) return n.relation=='Amizade' and math.abs(n.age-s.age)<=4 end) end,
  description=function(s,e) local n=person(s,e.target); return (n and n.name or 'Um amigo')..' quer que você abandone um interesse pessoal para se encaixar no grupo.' end,
  options={
   {label='Defender meus interesses',hint='Confiança +6; tensão +5; felicidade +4.',target=true,apply=function(s,e) relation(s,e.target,0,6,5); change(s,'happy',4) end},
   {label='Conversar e buscar um acordo',hint='Afinidade +5; comunicação +8.',target=true,apply=function(s,e) relation(s,e.target,5,3,-5); skill(s,'communication',8) end},
   {label='Manter distância',hint='Afinidade -8; tensão -5.',apply=function(s,e) relation(s,e.target,-8,-2,-5) end}
  }},
 {id='first_income',title='Um trabalho de férias',weight=4,
  eligible=function(s) return s.age>=14 and s.age<=20 and s.job==0 end,
  description=function() return 'Surgiu uma oportunidade de trabalho temporário nas férias. Você pode ganhar dinheiro ou aproveitar o tempo para aprender.' end,
  options={
   {label='Aceitar o trabalho',hint='R$ 750; negócios +5; energia -10.',apply=function(s) s.money=s.money+750; skill(s,'business',5); s.wellness.energy=clamp(s.wellness.energy-10) end},
   {label='Estudar por conta própria',hint='Inteligência +5; tecnologia +5.',apply=function(s) change(s,'intel',5); skill(s,'technology',5) end},
   {label='Aproveitar as férias',hint='Felicidade +8.',apply=function(s) change(s,'happy',8) end}
  }},
 {id='community_help',title='Uma iniciativa comunitária',weight=3,
  eligible=function(s) return s.age>=18 and s.age<=65 end,
  description=function() return 'Moradores estão organizando uma iniciativa para ajudar a comunidade. Seu tempo e suas habilidades podem fazer diferença.' end,
  options={
   {label='Participar da organização',hint='Comunicação +10; energia -8; retorno em 2 anos.',apply=function(s) skill(s,'communication',10); s.wellness.energy=clamp(s.wellness.energy-8); follow(s,'community_return',2) end},
   {label='Contribuir com R$ 250',hint='Felicidade +6.',cost=250,apply=function(s) change(s,'happy',6) end},
   {label='Não participar',hint='Sem penalidade.',apply=function() end}
  }},
 {id='community_return',title='O reconhecimento da comunidade',weight=0,
  eligible=function() return false end,
  description=function() return 'O grupo que você ajudou cresceu e convidou você para assumir novas responsabilidades.' end,
  options={
   {label='Aceitar o convite',hint='Comunicação +12; estresse +8; objetivo +10.',apply=function(s) skill(s,'communication',12); s.wellness.stress=clamp(s.wellness.stress+8); s.socialProfile.progress=clamp(s.socialProfile.progress+10) end},
   {label='Compartilhar minha experiência',hint='Felicidade +8; comunicação +5.',apply=function(s) change(s,'happy',8); skill(s,'communication',5) end}
  }},
 {id='business_order',title='Um contrato fora da rotina',weight=4,
  eligible=function(s) return s.age>=18 and s.economy.assets.business end,
  description=function() return 'Um cliente oferece um contrato para sua empresa. O projeto exige investimento inicial e só será concluído no próximo ano.' end,
  options={
   {label='Investir R$ 2.000 no contrato',hint='Negócios +8; resultado no próximo ano.',cost=2000,apply=function(s) skill(s,'business',8); follow(s,'business_result',1) end},
   {label='Negociar um serviço menor',hint='R$ 450; negócios +3.',apply=function(s) s.money=s.money+450; skill(s,'business',3) end},
   {label='Recusar o contrato',hint='Sem penalidade.',apply=function() end}
  }},
 {id='business_result',title='A entrega do contrato',weight=0,
  eligible=function() return false end,
  description=function(s) if not s.economy.assets.business then return 'Você vendeu a empresa antes da entrega. O cliente propõe encerrar o contrato amigavelmente.' end; return 'O prazo do contrato chegou. Você pode concluir a entrega ou aceitar um encerramento parcial.' end,
  options={
   {label='Concluir ou negociar o encerramento',hint='Empresa ativa: R$ 3.800; vendida: R$ 800.',apply=function(s) s.money=s.money+(s.economy.assets.business and 3800 or 800); skill(s,'business',6) end},
   {label='Encerrar sem novas obrigações',hint='R$ 600; energia +8.',apply=function(s) s.money=s.money+600; s.wellness.energy=clamp(s.wellness.energy+8) end}
  }},
 {id='parent_time',title='Um momento importante em família',weight=4,
  eligible=function(s) return s.age>=25 and contact(s,function(n) return n.relation=='Filho(a)' and n.age>=5 end) end,
  description=function(s,e) local n=person(s,e.target); return (n and n.name or 'Seu filho')..' gostaria que você estivesse presente em um dia importante.' end,
  options={
   {label='Estar presente',hint='Afinidade +12; confiança +10; energia -5.',target=true,apply=function(s,e) relation(s,e.target,12,10,-8); s.wellness.energy=clamp(s.wellness.energy-5) end},
   {label='Planejar outro momento juntos',hint='Afinidade +5; felicidade +3.',target=true,apply=function(s,e) relation(s,e.target,5,3,0); change(s,'happy',3) end},
   {label='Explicar que não posso ir',hint='Afinidade -3; tensão +3.',apply=function(s,e) relation(s,e.target,-3,0,3) end}
  }},
 {id='elder_mentor',title='Uma nova forma de deixar sua marca',weight=5,
  eligible=function(s) return s.age>=60 end,
  description=function() return 'Pessoas mais jovens querem ouvir suas experiências. Você pode ensinar, escrever suas memórias ou dedicar tempo a si mesmo.' end,
  options={
   {label='Ensinar o que aprendi',hint='Comunicação +10; objetivo +10.',apply=function(s) skill(s,'communication',10); s.socialProfile.progress=clamp(s.socialProfile.progress+10) end},
   {label='Escrever minhas memórias',hint='Arte +10; felicidade +7.',apply=function(s) skill(s,'creative',10); change(s,'happy',7) end},
   {label='Cuidar de mim',hint='Saúde +5; energia +10.',apply=function(s) change(s,'health',5); s.wellness.energy=clamp(s.wellness.energy+10) end}
  }}
}
for _,d in ipairs(stories) do definitions[#definitions+1]=d end
-- Civic events are enabled only by the civic layer.
local civicEvents={
 {id='local_theft',title='Um furto no bairro',weight=3,
  eligible=function(s) return s.civic and s.age>=16 and s.money>=200 and (s.civic.regions[s.location.city].safety<75) end,
  description=function() return 'Um objeto seu foi furtado. Você precisa decidir como lidar com o ocorrido.' end,
  options={
   {label='Registrar o ocorrido',hint='Perda de R$ 100; registro de ocorrência.',apply=function(s) s.money=math.max(0,s.money-100); s.civic.reports=s.civic.reports+1 end},
   {label='Seguir em frente',hint='Perda de R$ 200; felicidade -3.',apply=function(s) s.money=math.max(0,s.money-200); change(s,'happy',-3) end}
  }},
 {id='found_item',title='Um objeto perdido',weight=3,
  eligible=function(s) return s.civic and s.age>=18 end,
  description=function() return 'Você encontra um objeto de valor que pertence a outra pessoa.' end,
  options={
   {label='Entregar o objeto para devolução',hint='Reputação +8.',apply=function(s) s.civic.reputation=clamp(s.civic.reputation+8) end},
   {label='Ficar com o objeto',hint='Reputação -10; consequência jurídica no próximo ano.',apply=function(s) s.civic.reputation=clamp(s.civic.reputation-10); follow(s,'civil_hearing',1) end}
  }},
 {id='civil_hearing',title='Responsabilidade pelo objeto',weight=0,
  eligible=function() return false end,
  description=function() return 'A pessoa que perdeu o objeto apresentou uma reclamação. Você precisa reparar o prejuízo segundo as regras fictícias do jogo.' end,
  options={
   {label='Reparar e reconhecer a responsabilidade',hint='R$ 300 em restituição; reputação +4.',apply=function(s) local paid=math.min(300,s.money); s.money=s.money-paid; s.economy.debt=s.economy.debt+300-paid; s.civic.paidFines=s.civic.paidFines+paid; s.civic.violations=s.civic.violations+1; s.civic.reputation=clamp(s.civic.reputation+4) end},
   {label='Aceitar a decisão sem acordo',hint='R$ 500 em encargos; reputação -5.',apply=function(s) local paid=math.min(500,s.money); s.money=s.money-paid; s.economy.debt=s.economy.debt+500-paid; s.civic.paidFines=s.civic.paidFines+paid; s.civic.violations=s.civic.violations+1; s.civic.reputation=clamp(s.civic.reputation-5) end}
  }},
 {id='local_recovery',title='Recuperação do bairro',weight=3,
  eligible=function(s) return s.civic and s.age>=16 and s.civic.regions[s.location.city].cycle=='Melhoria dos serviços' end,
  description=function() return 'Uma iniciativa local convida moradores a ajudar a recuperar espaços comunitários.' end,
  options={
   {label='Participar',hint='Reputação +8; felicidade +5.',apply=function(s) s.civic.reputation=clamp(s.civic.reputation+8); change(s,'happy',5) end},
   {label='Não participar',hint='Sem penalidade.',apply=function() end}
  }}
}
for _,d in ipairs(civicEvents) do definitions[#definitions+1]=d end
local groupEvents={
 {id='circle_invite',title='Um convite do seu círculo',weight=4,
  eligible=function(s)
   if not s.circles then return false end
   for _,id in ipairs(s.circles.friends) do
    local n=person(s,id)
    if n and n.location.city==s.location.city and n.bond>=55 then return id end
   end
   return false
  end,
  description=function(s,e) local n=person(s,e.target); return (n and n.name or 'Uma amizade')..' está organizando um encontro de amigos e convidou você.' end,
  options={
   {label='Aceitar o convite',hint='Afinidade +8; confiança +5; felicidade +6.',target=true,apply=function(s,e) relation(s,e.target,8,5,-3); change(s,'happy',6); s.circles.invites=s.circles.invites+1 end},
   {label='Recusar educadamente',hint='Sem penalidade.',apply=function() end}
  }},
 {id='club_project',title='Uma atividade especial no clube',weight=3,
  eligible=function(s) return s.circles and s.circles.city==s.location.city and next(s.circles.memberships)~=nil end,
  description=function() return 'Seu clube está preparando uma atividade especial para os associados. Você pode ajudar na organização ou participar como visitante.' end,
  options={
   {label='Ajudar a organizar',hint='Comunicação +8; reputação +3; energia -5.',apply=function(s) skill(s,'communication',8); s.civic.reputation=clamp(s.civic.reputation+3); s.wellness.energy=clamp(s.wellness.energy-5) end},
   {label='Participar como convidado',hint='Felicidade +5.',apply=function(s) change(s,'happy',5) end},
   {label='Não participar',hint='Sem penalidade.',apply=function() end}
  }}
}
for _,d in ipairs(groupEvents) do definitions[#definitions+1]=d end
local byId={}
for _,d in ipairs(definitions) do byId[d.id]=d end
M.eventCount=#definitions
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
   local keep=false
   if e.owner==s.uid then
    if e.kind=='story' then
     if s.events.pending then keep=true
     elseif byId[e.id] then s.events.pending={id=e.id,target=e.uid}; s.events.last[e.id]=s.social.year; log(s,'Sua história continua: '..byId[e.id].title..'.') end
    elseif e.kind=='school' then change(s,'intel',3); log(s,'O projeto escolar rendeu novos aprendizados.')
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
   if not keep then table.remove(list,i) end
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
 if s.alive then consequences(s); if not s.events.pending and math.random(100)<=65 then generate(s) end end
 return true
end
function M.succeed(s,index)
 local ok,msg=base.succeed(s,index); if not ok then return ok,msg end
 s.events.pending=false; s.events.scheduled={}; s.events.last={}
 return true,msg
end
return M
