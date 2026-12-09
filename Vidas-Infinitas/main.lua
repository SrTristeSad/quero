local sim=require('ambitions')
local avatar=require('avatar')
local store=require('save_store')
local Scene=require('scene_state')
local SceneRender=require('scene_render')
local scene=Scene.new()
local sceneOwner,homePage=nil,1
local s,tab,selected,notice,offset='','Vida',1,'',0
local buttons,fonts={},{}
local careerPage,jobPage=1,1
local publicChoice,workPage=1,1
local healthPage=1
local hobbyChoice,tripChoice=1,2
local financePage,propertyChoice,propertyPage,sectorChoice=1,1,1,1
local cityChoice,districtChoice=1,2
local residencePage=1
local socialPage=1
local romanceStyle=1
local clubChoice=1
local goalChoice,interestChoice=1,1
local W,H=1100,720
local mobile=false
local mobileScreen='Conteúdo'
local legacyPage,childPage,historyPage=1,1,1
local ambitionChoice=1
local careChoice,adoptChoice=1,1
local scale,ox,oy=1,0,0
local hoverDx,hoverDy=0,0
local C={bg={.94,.95,.97},white={1,1,1},ink={.12,.17,.23},muted={.38,.44,.51},line={.86,.89,.92},accent={.13,.38,.72},pale={.89,.93,.99},green={.13,.57,.39},red={.78,.25,.29},gold={.84,.57,.18}}
local function color(c) love.graphics.setColor(c) end
local function rect(x,y,w,h,c,r) color(c); love.graphics.rectangle('fill',x,y,w,h,r or 0,r or 0) end
local function text(t,x,y,size,c,w,align) love.graphics.setFont(fonts[size] or fonts[14]); color(c or C.ink); if w then love.graphics.printf(tostring(t),x,y,w,align or 'left') else love.graphics.print(tostring(t),x,y) end end
local function save() local ok,msg=store.save(love.filesystem,sim,s); if not ok then notice=msg end; return ok end
local function act(id,arg) local ok,msg=sim.act(s,id,arg); notice=msg; if ok then save() end; return ok end
local function btn(x,y,w,h,title,fn,enabled,primary)
 if enabled==nil then enabled=true end
 local mx,my=love.mouse.getPosition(); mx,my=(mx-ox)/scale-hoverDx,(my-oy)/scale-hoverDy
 local hover=enabled and mx>=x and mx<=x+w and my>=y and my<=y+h
 rect(x,y,w,h,not enabled and C.line or primary and (hover and {.10,.31,.60} or C.accent) or hover and C.pale or {.96,.97,.98},8)
 text(title,x+8,y+(h-17)/2,14,not enabled and C.muted or primary and C.white or C.ink,w-16,'center')
 if enabled then buttons[#buttons+1]={x=x,y=y,w=w,h=h,fn=fn} end
end
local function action(x,y,w,title,id,arg) local ok,why=sim.available(s,id,arg); btn(x,y,w,36,title,function() act(id,arg) end,ok); return why end
local function panel(x,y,w,h) rect(x,y,w,h,C.white,12) end
local function bar(x,y,w,label,v,c) text(label,x,y,14); text(v..'/100',x,y,12,C.muted,w,'right'); rect(x,y+23,w,8,C.line,4); rect(x,y+23,w*v/100,8,c,4) end
local function newlife() s=sim.new(); scene=Scene.new(); sceneOwner=s.uid; homePage=1; tab='Vida'; selected=1; offset=0; notice='Uma nova vida começou.'; save() end
function love.load()
 math.randomseed(os.time()); for _,i in ipairs({12,14,16,20,24,32,44}) do fonts[i]=love.graphics.newFont(i) end
 local loaded,source=store.load(love.filesystem,sim)
 if loaded then
  s=loaded
  if source=='backup' then notice='Partida recuperada da cópia de segurança.' end
 elseif source=='corrupt' then
  s=sim.new(); notice='Salvamento danificado. Nova sessão sem sobrescrever os dados originais.'
 else newlife() end
end
local function home()
 if sceneOwner~=s.uid then scene=Scene.new(); sceneOwner=s.uid end
 text('Minha vida',302,180,24)
 for i,label in ipairs({'Quarto','Sala','Cozinha','Atributos'}) do
  btn(302+(i-1)*108,218,104,34,label,function() homePage=i; if i<4 then Scene.select(scene,i) end end,true,homePage==i)
 end
 if homePage==4 then
  local attrs={{'Saúde',s.health,C.green},{'Felicidade',s.happy,C.gold},{'Inteligência',s.intel,C.accent},{'Força',s.strength,C.red},{'Carisma',s.charisma,{.55,.35,.73}}}
  for i,a in ipairs(attrs) do bar(302,270+(i-1)*47,430,a[1],a[2],a[3]) end
  action(302,536,208,'Praticar exercícios','exercise'); action(520,536,212,'Descansar','rest')
  action(302,580,208,'Estudar','study'); action(520,580,212,'Conhecer alguém','meet')
  return
 end
 local g=love.graphics; g.push(); g.translate(302,264)
 SceneRender.room(scene,s.economy.assets.house); SceneRender.character(s,scene); g.pop()
 local room=Scene.rooms[scene.room]
 for i,o in ipairs(room.objects) do
  local idx=i; local enabled=sim.available(s,o.action)
  if enabled then
   buttons[#buttons+1]={x=302+o.x,y=264+o.y,w=o.w,h=o.h,fn=function() if act(o.action) then Scene.start(scene,idx) end end}
  end
  text(o.label,302+o.x,264+o.y+o.h-18,12,enabled and C.ink or C.muted,o.w,'center')
 end
 text('Clique nos objetos para interagir.',302,534,12,C.muted,430)
 text('Saúde '..s.health..' | Energia '..s.wellness.energy..' | Felicidade '..s.happy,302,558,14,C.ink,430)
 action(302,586,208,'Conhecer alguém','meet')
 btn(520,586,212,36,'Ver atributos',function() homePage=4 end,true)
end
function love.update(dt)
 if s and type(s)=='table' then Scene.update(scene,dt) end
end
local function career()
 local c=s.career
 text('Educação e carreira',302,180,24)
 for i,label in ipairs({'Educação','Habilidades','Empregos','Fama'}) do
  btn(302+(i-1)*108,218,104,34,label,function() careerPage=i end,true,careerPage==i)
 end
 if careerPage==1 then
  text(sim.stage(s)..' | '..s.edu..'/16 anos',302,272,16)
  text('Escola: '..sim.schools[c.school].label,302,312,14)
  action(302,339,208,'Escola pública','school',1); action(520,339,212,'Escola particular','school',2)
  text('Universidade: '..sim.colleges[c.college].label,302,394,14)
  action(302,421,208,'Universidade pública','college',1); action(520,421,212,'Universidade particular','college',2)
  action(302,488,430,'Estudar este ano — R$ '..sim.tuition(s),'study')
  text('Fundamental: 9 anos | Médio: 3 anos | Superior: 4 anos.',302,545,14,C.muted,430)
  text('Instituições particulares custam mais e dão bônus de aprendizado.',302,581,12,C.muted,430)
 elseif careerPage==2 then
  for i,k in ipairs(sim.skills) do
   local y=270+(i-1)*58
   text(k.label..(c.certificates[k.key] and ' · certificado' or ''),302,y,14)
   text(c.skills[k.key]..'/100',302,y+20,12,C.muted)
   rect(375,y+23,158,6,C.line,3); rect(375,y+23,158*c.skills[k.key]/100,6,C.accent,3)
   action(554,y,178,'Curso R$ '..k.cost,'train',k.key)
  end
 elseif careerPage==4 then
  local f=s.publicLife; local d=sim.publicCareers[publicChoice]
  text('Carreira pública',302,266,20)
  text('Seguidores: '..f.followers..' | Fama: '..f.fame..'/100',302,299,14)
  text('Reputação pública: '..f.reputation..'/100 | Renda anual R$ '..f.lastIncome,302,323,12,C.muted,430)
  btn(302,351,42,32,'<',function() publicChoice=(publicChoice-2)%#sim.publicCareers+1 end,true)
  text(d.name,350,358,16,C.ink,334,'center')
  btn(690,351,42,32,'>',function() publicChoice=publicChoice%#sim.publicCareers+1 end,true)
  action(302,391,430,f.track==publicChoice and 'Carreira selecionada' or 'Iniciar carreira','public_track',publicChoice)
  local active=sim.publicCareers[f.track]
  action(302,434,208,active and ('Lançar R$ '..sim.publicCost(s,f.track)) or 'Lançar obra','release')
  action(520,434,212,'Divulgar','publicity')
  action(302,477,430,'Parceria comercial','sponsor')
  text('Catálogo: '..#f.works..'/60 | Total recebido: R$ '..f.totalIncome,302,521,12,C.muted,430)
  local pages=math.max(1,math.ceil(#f.works/2)); workPage=math.min(workPage,pages)
  for j=1,2 do local w=f.works[#f.works-(workPage-1)*2-j+1]; if w then text(w.title..' | Qualidade '..w.quality..' | R$ '..w.earned,302,543+(j-1)*19,12,C.ink,430) end end
  btn(302,589,120,32,'Anterior',function() workPage=workPage-1 end,workPage>1)
  text(workPage..'/'..pages,428,597,12,C.muted,178,'center')
  btn(612,589,120,32,'Próximo',function() workPage=workPage+1 end,workPage<pages)
 else
  text('Salário: R$ '..sim.monthlyPay(s)..'/mês | Nível '..c.rank..'/3',302,268,14)
  text('Desempenho: '..c.performance..'/100 | Experiência: '..c.tenure..' anos',302,291,12,C.muted)
  action(302,317,140,'Dedicar-se','work'); action(447,317,140,'Promoção','promote'); action(592,317,140,'Pedir demissão','quit')
  for i=1,4 do
   local id=(jobPage-1)*4+i; local j=sim.jobs[id]
   if j then
    local y=365+(i-1)*52
    text(j.title,302,y,14); text('R$ '..sim.localSalary(s,id)..' | '..j.age..'+ | '..j.edu..' anos de estudo',302,y+19,12,C.muted)
    local ok,reason=sim.available(s,'job',id)
    btn(595,y,137,33,s.job==id and 'Atual' or 'Entrevista '..sim.interviewChance(s,id)..'%',function() act('job',id) end,ok)
    if j.skill then text(j.skill..' '..j.level,302,y+34,12,C.muted) end
   end
  end
  btn(302,581,104,34,'Anterior',function() jobPage=jobPage-1 end,jobPage>1)
  text(jobPage..' / '..math.ceil(#sim.jobs/4),412,589,12,C.muted,94,'center')
  btn(512,581,104,34,'Próximo',function() jobPage=jobPage+1 end,jobPage*4<#sim.jobs)
  action(622,581,110,'Bico','side')
 end
end
local function social()
 text('Relacionamentos',302,180,24)
 for i,label in ipairs({'Pessoas','Ações','Perfil','Vida NPC','Romance','Grupos'}) do
  btn(302+(i-1)*72,215,69,34,label,function() socialPage=i end,true,socialPage==i)
 end
 if socialPage==3 then
  local p=s.socialProfile
  text('Meus interesses: '..table.concat(p.interests,', '),302,274,16,C.ink,430)
  text('Objetivo: '..p.goal,302,310,16)
  bar(302,345,430,'Progresso do objetivo',p.progress,C.green)
  text('Escolher objetivo',302,401,14)
  btn(302,425,46,36,'<',function() goalChoice=(goalChoice-2)%#sim.goals+1 end,true)
  action(354,425,326,sim.goals[goalChoice],'goal',goalChoice)
  btn(686,425,46,36,'>',function() goalChoice=goalChoice%#sim.goals+1 end,true)
  text('Novo interesse',302,481,14)
  btn(302,505,46,36,'<',function() interestChoice=(interestChoice-2)%#sim.interests+1 end,true)
  action(354,505,326,sim.interests[interestChoice],'interest',interestChoice)
  btn(686,505,46,36,'>',function() interestChoice=interestChoice%#sim.interests+1 end,true)
  text('Escolhas consomem uma ação e influenciam sua trajetória.',302,571,14,C.muted,430)
  return
 end
 local n=s.npcs[selected] or s.npcs[1]
 if socialPage==1 then
  text('Contatos ('..#s.npcs..')',302,264,14); action(553,258,179,'Conhecer alguém','meet')
  for i=1,math.min(5,#s.npcs-offset) do
   local idx=i+offset; local p=s.npcs[idx]; local y=306+(i-1)*43
   rect(302,y,208,39,idx==selected and C.pale or {.96,.97,.98},6)
   text(p.name,310,y+3,14,C.ink,190); text(p.relation..' · '..(p.alive and p.age..' anos' or 'Falecido(a)'),310,y+20,12,C.muted,190)
   buttons[#buttons+1]={x=302,y=y,w=208,h=39,fn=function() selected=idx end}
  end
  btn(302,527,100,32,'Anterior',function() offset=math.max(0,offset-5) end,offset>0)
  btn(410,527,100,32,'Próximo',function() offset=offset+5 end,offset+5<#s.npcs)
  if n then
   avatar.draw(n,525,305,43); text(n.name,574,306,14,C.ink,158); text(n.relation..' | '..n.age..' anos',574,332,12,C.muted,158)
   text(n.personality..' | '..sim.status(s,selected),525,357,14,C.ink,207)
   text(n.job,525,396,12,C.muted,207)
   bar(525,423,207,'Afinidade',n.bond,C.green)
   btn(525,475,207,36,'Ver interações',function() socialPage=2 end,true,true)
   local eligible=false; for _,idx in ipairs(sim.heirs(s)) do if idx==selected then eligible=true end end
   btn(525,525,207,36,'Continuar como filho(a)',function() local ok,msg=sim.succeed(s,selected); notice=msg; if ok then tab='Vida'; selected=1; offset=0; socialPage=1; save() end end,eligible,true)
  end
 elseif socialPage==6 then
  local d=sim.clubs[clubChoice]; local c=s.circles
  text('Clubes e círculo de amizade',302,266,18)
  btn(302,301,42,32,'<',function() clubChoice=(clubChoice-2)%#sim.clubs+1 end,true)
  text(d.name,350,308,14,C.ink,334,'center')
  btn(690,301,42,32,'>',function() clubChoice=clubChoice%#sim.clubs+1 end,true)
  text('Contatos com interesses em comum: '..#sim.clubRoster(s,clubChoice),302,341,12,C.muted,430)
  if c.memberships[clubChoice] then
   action(302,365,208,'Reunião R$ '..sim.clubCost(s,clubChoice),'club_meet',clubChoice)
   action(520,365,212,'Sair do clube','club_leave',clubChoice)
  else action(302,365,430,'Entrar R$ '..sim.clubCost(s,clubChoice),'club_join',clubChoice) end
  local roster=sim.circleRoster(s); local localCount=0
  for _,v in ipairs(roster) do if v.localMember then localCount=localCount+1 end end
  text('Meu círculo: '..#roster..'/6 | Na cidade: '..localCount,302,414,14,C.ink,430)
  text('Contato selecionado: '..(n and n.name or 'Nenhum'),302,439,12,C.muted,430)
  action(302,462,208,'Convidar amigo','circle_add',selected)
  action(520,462,212,'Retirar do círculo','circle_remove',selected)
  action(302,505,430,'Encontro em grupo R$ '..sim.partyCost(s),'circle_party')
  text('Reuniões: '..c.meetings..' | Festas: '..c.parties..' | Convites aceitos: '..c.invites,302,554,12,C.muted,430)
  local names={}; for _,v in ipairs(roster) do names[#names+1]=v.person.name end
  text(#names>0 and table.concat(names,', ') or 'Nenhum amigo no círculo.',302,579,12,C.muted,430)
 elseif socialPage==5 and n then
  local p=s.romanceProfile; local r=sim.romanceInfo(s,selected)
  text('Preferências e encontros (18+)',302,264,18)
  btn(302,294,208,34,sim.identities[p.gender],function() act('romance_gender',p.gender%#sim.identities+1) end,s.alive and s.age>=18)
  btn(520,294,212,34,sim.preferences[p.preference],function() act('romance_preference',p.preference%#sim.preferences+1) end,s.alive and s.age>=18)
  text('Contato: '..n.name..' | '..sim.identities[n.romanceProfile.gender],302,341,14,C.ink,430)
  text('Preferência do contato: '..sim.preferences[n.romanceProfile.preference],302,365,12,C.muted,430)
  text('Interesse: '..r.interest..'/100 | Encontros: '..r.dates,302,389,14,C.ink,430)
  btn(302,421,42,32,'<',function() romanceStyle=(romanceStyle-2)%#sim.dateStyles+1 end,true)
  text(sim.dateStyles[romanceStyle],350,429,14,C.ink,334,'center')
  btn(690,421,42,32,'>',function() romanceStyle=romanceStyle%#sim.dateStyles+1 end,true)
  action(302,462,430,'Convidar para encontro — R$ '..sim.dateCost(s,romanceStyle),'romance_outing',{index=selected,style=romanceStyle})
  action(302,505,208,'Pedir namoro','date',selected)
  action(520,505,212,'Retomar amizade','restore_friendship',selected)
  text('O interesse é independente da amizade. Recusas bloqueiam novas tentativas naquele ano.',302,557,12,C.muted,430)
  text('Casamento exige confiança e baixa tensão.',302,595,12,C.muted,430)
 elseif socialPage==4 and n then
  local a=sim.npcLife(s,selected)
  avatar.draw(n,302,266,64); text(n.name,378,270,20,C.ink,354)
  text(n.age..' anos | '..sim.cities[n.location.city].name,378,304,14,C.muted,354)
  text(n.job..' | Nível '..a.rank..'/3',302,343,14,C.ink,430)
  text('Objetivo: '..n.socialProfile.goal..' | Progresso '..n.socialProfile.progress..'%',302,369,12,C.muted,430)
  text('Saldo R$ '..n.money..' | Dívida R$ '..a.debt,302,392,14,C.ink,430)
  text('Receita anual R$ '..a.lastIncome..' | Despesas R$ '..a.lastCost,302,418,12,C.muted,430)
  bar(302,445,430,'Felicidade',a.happiness,C.gold)
  text('Acontecimentos pessoais',302,493,16)
  local y=520
  for i=1,math.min(3,#a.history) do
   local e=a.history[i]; local _,lines=fonts[12]:getWrap(e.text,430); local h=#lines*15+7
   if y+h>631 then break end
   text(e.age..' anos: '..e.text,302,y,12,C.muted,430); y=y+h
  end
  if #a.history==0 then text('Nenhum acontecimento registrado.',302,525,12,C.muted) end
 elseif n then
  local r=sim.relationship(s,selected); local profile=n.socialProfile
  text(n.name..' · '..sim.status(s,selected),302,269,16,C.ink,430)
  text(table.concat(profile.interests,', ')..' | Objetivo: '..profile.goal,302,294,12,C.muted,430)
  text('Compatibilidade: '..sim.compatibility(s,n)..'% | Afinidade: '..n.bond..'/100',302,316,12,C.muted,430)
  text('Confiança: '..r.trust..' | Tensão: '..r.tension,302,336,14)
  action(302,365,140,'Conversar','talk',selected); action(447,365,140,'Atividade juntos','activity',selected); action(592,365,140,'Presente R$ 100','gift',selected)
  action(302,408,140,'Discutir','disagree',selected); action(447,408,140,'Reconciliar','apologize',selected); action(592,408,140,'Namorar','date',selected)
  action(302,451,140,'Casar','marry',selected); action(447,451,140,'Separar','breakup',selected); action(592,451,140,'Ter filho(a)','child',selected)
  text('Memórias recentes',302,503,16)
  local y=531
  for i=1,math.min(3,#r.memories) do
   local event=r.memories[i]
   local _,lines=fonts[12]:getWrap(event.text,430); local h=#lines*15+9
   if y+h>642 then break end
   text(event.text,302,y,12,C.muted,430); y=y+h
  end
  if #r.memories==0 then text('Nenhuma memória registrada ainda.',302,532,12,C.muted) end
 end
end
local function residence()
 local city=sim.city(s); local area=sim.district(s); local r=sim.region(s)
 text('Moradia e sociedade',302,180,24)
 btn(302,215,208,36,'Localização',function() residencePage=1 end,true,residencePage==1)
 btn(520,215,212,36,'Sociedade',function() residencePage=2 end,true,residencePage==2)
 if residencePage==2 then
  text(city.name..' | '..r.cycle,302,270,18,C.ink,430)
  text('Preços: '..r.prices..'% | Variação anual: '..r.inflation..'%',302,305,14)
  text('Mercado de emprego: '..(r.employment>=0 and '+' or '')..r.employment,302,330,14)
  bar(302,362,430,'Segurança regional',r.safety,C.green)
  bar(302,410,430,'Reputação',s.civic.reputation,C.accent)
  text('Ocorrências registradas: '..s.civic.reports..' | Responsabilidades: '..s.civic.violations,302,457,12,C.muted,430)
  text('Encargos já pagos: R$ '..s.civic.paidFines,302,481,14)
  action(302,512,430,'Contribuir para a comunidade','volunteer')
  text('Índices e regras jurídicas fictícios. A economia muda a cada ano.',302,567,12,C.muted,430)
  return
 end
 text(city.name..' | '..city.country,302,269,18)
 text('Bairro: '..area.name,302,295,14,C.muted)
 text('Salários: '..math.floor(city.salary*r.wage/100)..'% | Custo: '..math.floor(city.cost*area.cost*r.prices/10000)..'%',302,320,14)
 local d=sim.cities[cityChoice]; local dr=sim.region(s,cityChoice)
 btn(302,375,42,36,'<',function() cityChoice=(cityChoice-2)%#sim.cities+1 end,true)
 text(d.name..' | '..d.country,350,384,14,C.ink,334,'center')
 btn(690,375,42,36,'>',function() cityChoice=cityChoice%#sim.cities+1 end,true)
 for i,n in ipairs(sim.districts) do btn(302+(i-1)*145,424,140,34,n.name,function() districtChoice=i end,true,districtChoice==i) end
 text('Destino: salários '..math.floor(d.salary*dr.wage/100)..'% | custo '..math.floor(d.cost*sim.districts[districtChoice].cost*dr.prices/10000)..'%',302,477,14,C.muted)
 action(302,505,430,'Mudar — R$ '..sim.movePrice(s,cityChoice,districtChoice),'move',{city=cityChoice,district=districtChoice})
 text('Mudar de cidade encerra o emprego. Parceiro e filhos menores mudam juntos. Venda a casa antes.',302,558,14,C.muted,430)
end
local function finance()
 local e=s.economy; local ent=s.enterprise
 text('Finanças e patrimônio',302,180,24)
 for i,label in ipairs({'Resumo','Empresa','Imóveis'}) do
  btn(302+(i-1)*145,216,140,34,label,function() financePage=i end,true,financePage==i)
 end
 if financePage==1 then
  text('Patrimônio líquido: R$ '..sim.netWorth(s),302,265,16)
  text('Dívida: R$ '..e.debt..' | Juros anuais: 8%',302,292,12,C.muted)
  for i,key in ipairs({'house','car','business'}) do
   local item=sim.catalog[key]; local y=319+(i-1)*48
   text(item.label..(e.assets[key] and ' (possui)' or ''),302,y,14)
   text('R$ '..(e.assets[key] and sim.resale(s,key) or item.price),302,y+19,12,C.muted)
   action(620,y,112,e.assets[key] and 'Vender' or 'Comprar',e.assets[key] and 'sell' or 'buy',key)
  end
  action(302,470,208,'Empréstimo R$ 5.000','loan')
  action(520,470,212,'Pagar até R$ 5.000','repay')
  action(302,513,430,e.retired and 'Aposentado(a)' or 'Solicitar aposentadoria','retire')
  text('Anos trabalhados: '..e.yearsWorked..'/10 | idade mínima 65',302,557,12,C.muted,430)
  text('Receita anual: R$ '..e.lastIncome..' | custos extras: R$ '..e.lastCost,302,581,12,C.muted,430)
  text('Juros: R$ '..e.lastInterest..' | dependentes: '..sim.dependents(s),302,605,12,C.muted,430)
 elseif financePage==2 then
  local c=ent.company
  if not c then
   text('Você ainda não possui uma empresa.',302,280,16)
   action(302,328,430,'Abrir empresa — R$ 18.000','buy','business')
   return
  end
  text(sim.sectors[c.sector].name..' | Nível '..c.level..'/5',302,267,16)
  text('Sede: '..sim.cities[c.city].name..' | Funcionários: '..c.staff..'/'..c.level*2,302,294,14,C.muted,430)
  text('Receita: R$ '..c.lastRevenue..' | despesas: R$ '..c.lastExpense,302,324,12,C.muted,430)
  text('Resultado anual: R$ '..c.lastProfit,302,345,16,c.lastProfit>=0 and C.green or C.red)
  action(302,380,208,'Contratar — R$ 2.500','hire')
  action(520,380,212,'Desligar — R$ 1.500','fire')
  action(302,424,208,'Expandir — R$ '..10000*c.level,'upgrade')
  action(520,424,212,'Divulgar — R$ 1.000','advertise')
  text('Campanha: '..c.marketing..'/3 | Alterar setor (sem funcionários)',302,474,12,C.muted,430)
  for i,sector in ipairs(sim.sectors) do action(302+(i-1)*145,500,140,sector.name,'sector',i) end
  text('Troca de setor: R$ 3.000. Salários e custos variam pela sede.',302,557,12,C.muted,430)
  text('A empresa pode dar prejuízo e gerar dívida.',302,586,14,C.muted,430)
 else
  text('Carteira de imóveis: '..#ent.properties..'/20',302,265,16)
  text('Aluguel recebido: R$ '..ent.lastRent..' | manutenção: R$ '..ent.lastPropertyCost,302,292,12,C.muted,430)
  local item=sim.properties[propertyChoice]
  btn(302,318,42,34,'<',function() propertyChoice=(propertyChoice-2)%#sim.properties+1 end,true)
  text(item.name,350,326,14,C.ink,334,'center')
  btn(690,318,42,34,'>',function() propertyChoice=propertyChoice%#sim.properties+1 end,true)
  action(302,360,430,'Comprar — R$ '..sim.propertyPrice(propertyChoice,s.location.city,s.location.district),'buy_property',propertyChoice)
  local maxPage=math.max(1,math.ceil(#ent.properties/3)); propertyPage=math.min(propertyPage,maxPage)
  for i=1,3 do
   local a=ent.properties[(propertyPage-1)*3+i]
   if a then
    local y=411+(i-1)*52
    text(sim.properties[a.kind].name..' #'..a.id,302,y,14)
    text(sim.cities[a.city].name..' | '..(a.listed and (a.occupied and 'Alugado' or 'Anunciado') or 'Vazio'),302,y+19,12,C.muted,240)
    action(550,y,87,a.listed and 'Retirar' or 'Anunciar','list_property',a.id)
    action(645,y,87,'Vender','sell_property',a.id)
   end
  end
  btn(302,580,120,34,'Anterior',function() propertyPage=propertyPage-1 end,propertyPage>1)
  text(propertyPage..' / '..maxPage,429,588,12,C.muted,176,'center')
  btn(612,580,120,34,'Próximo',function() propertyPage=propertyPage+1 end,propertyPage<maxPage)
 end
end
local function health()
 local w=s.wellness
 text('Saúde e bem-estar',302,180,24)
 for i,label in ipairs({'Cuidados','Rotina','Hábitos','Lazer'}) do
  btn(302+(i-1)*108,218,104,34,label,function() healthPage=i end,true,healthPage==i)
 end
 if healthPage==1 then
  bar(302,270,430,'Saúde',s.health,C.green)
  bar(302,315,430,'Energia',w.energy,C.accent)
  bar(302,360,430,'Estresse (menor é melhor)',w.stress,C.red)
  action(302,407,208,'Consulta — R$ 150','doctor')
  action(520,407,212,'Descansar','rest')
  local y=459
  for _,key in ipairs({'cold','injury','chronic'}) do
   local d=sim.conditions[key]; local c=w.conditions[key]
   text(d.label,302,y,14)
   text(not c and 'Ausente' or c.controlled and 'Controlada' or 'Ativa',302,y+19,12,C.muted)
   action(554,y,178,'Tratar — R$ '..d.cost,'treat',key)
   y=y+52
  end
 elseif healthPage==2 then
  local scores={nutrition=w.food,sleep=w.energy,hygiene=w.clean,leisure=w.mood}
  for i,r in ipairs(sim.routines) do
   local y=270+(i-1)*75
   text(r.label..' | '..scores[r.key]..'/100',302,y,14)
   for level,label in ipairs(r.options) do
    local arg={key=r.key,level=level}
    local ok=sim.available(s,'routine',arg)
    btn(302+(level-1)*145,y+25,140,34,label,function() act('routine',arg) end,ok,w[r.key]==level)
   end
  end
  text('Custo adicional anual: R$ '..sim.annualCost(s),302,579,14,C.muted,430)
  text('Rotinas persistem; trocar uma consome uma ação.',302,605,12,C.muted,430)
 elseif healthPage==4 then
  local h=sim.hobbies[hobbyChoice]; local l=s.leisure
  text('Hobbies e viagens',302,266,20)
  btn(302,301,42,32,'<',function() hobbyChoice=(hobbyChoice-2)%#sim.hobbies+1 end,true)
  text(h.name,350,307,16,C.ink,334,'center')
  btn(690,301,42,32,'>',function() hobbyChoice=hobbyChoice%#sim.hobbies+1 end,true)
  bar(302,342,430,'Nível de prática',l.levels[hobbyChoice],C.accent)
  action(302,390,208,'Praticar R$ '..sim.practiceCost(s,hobbyChoice),'practice',hobbyChoice)
  action(520,390,212,'Competir','contest',hobbyChoice)
  text('Vitórias: '..l.wins..' | Competições a partir do nível 35.',302,432,12,C.muted,430)
  local d=sim.cities[tripChoice]
  btn(302,463,42,32,'<',function() tripChoice=(tripChoice-2)%#sim.cities+1 end,true)
  text(d.name..' | '..d.country,350,470,14,C.ink,334,'center')
  btn(690,463,42,32,'>',function() tripChoice=tripChoice%#sim.cities+1 end,true)
  action(302,505,430,'Viajar R$ '..sim.travelCost(s,tripChoice),'trip',tripChoice)
  action(302,548,430,'Passeio local','outing')
  text('Visitas ao destino: '..(l.visits[tripChoice] or 0)..' | Passeios: '..l.outings,302,594,12,C.muted,430)
 else
  text('Hábitos e bem-estar',302,270,20)
  bar(302,309,430,'Dependência de tabaco',w.smoking,C.red)
  bar(302,359,430,'Dependência de álcool',w.drinking,C.red)
  action(302,411,208,'Buscar apoio: tabaco','support','smoking')
  action(520,411,212,'Buscar apoio: álcool','support','drinking')
  action(302,457,430,'Reservar tempo para lazer','relax')
  action(302,503,208,'Adotar hábito de fumar','habit','smoking')
  action(520,503,212,'Adotar hábito de beber','habit','drinking')
  text('Hábitos prejudiciais disponíveis apenas para adultos. Eles aumentam o desgaste anual; buscar apoio reduz a dependência.',302,555,14,C.muted,430)
 end
end
local function legacy()
 text('Legado e identidade',302,180,24)
 for i,label in ipairs({'Visual','Família','Prêmios','História','Criação','Metas'}) do
  btn(302+(i-1)*72,216,69,36,label,function() legacyPage=i end,true,legacyPage==i)
 end
 if legacyPage==1 then
  avatar.draw(s,302,280,140)
  text(s.name,460,287,20,C.ink,270)
  text(s.age..' anos | Geração '..s.generation,460,326,14,C.muted,270)
  for i,k in ipairs({'skin','hair','style','shirt'}) do
   local labels={skin='Tom de pele',hair='Cor do cabelo',style='Penteado',shirt='Roupa'}
   action(302+((i-1)%2)*218,445+math.floor((i-1)/2)*48,208,labels[k]..' '..s.appearance[k],'appearance',k)
  end
  text('Personalizar não consome ações anuais.',302,555,14,C.muted,430)
 elseif legacyPage==2 then
  local parents,children=sim.family(s)
  local function node(p,x,y,w)
   rect(x,y,w,74,C.pale,9); avatar.draw(p,x+6,y+7,46)
   text(p.name,x+58,y+7,12,C.ink,w-64); text(p.age..' anos',x+58,y+48,12,C.muted,w-64)
  end
  for i=1,math.min(2,#parents) do node(parents[i].person,302+(i-1)*218,270,208) end
  if #parents==0 then text('Pais não registrados.',302,290,14,C.muted) end
  rect(516,344,2,24,C.line); node(s,411,368,208)
  rect(516,442,2,24,C.line)
  local pages=math.max(1,math.ceil(#children/2)); childPage=math.min(childPage,pages)
  for i=1,2 do local c=children[(childPage-1)*2+i]; if c then node(c.person,302+(i-1)*218,466,208) end end
  if #children==0 then text('Sem filhos registrados.',302,487,14,C.muted,430,'center') end
  btn(302,565,120,34,'Anterior',function() childPage=childPage-1 end,childPage>1)
  text('Filhos '..#children..' | '..childPage..'/'..pages,428,574,12,C.muted,178,'center')
  text('Irmãos: '..#sim.siblings(s),302,615,12,C.muted,430)
  btn(612,565,120,34,'Próximo',function() childPage=childPage+1 end,childPage<pages)
 elseif legacyPage==3 then
  for i,a in ipairs(sim.achievements) do
   local y=265+(i-1)*45; local unlocked=s.achievements[a.id]
   rect(302,y,430,41,unlocked and C.pale or C.bg,6)
   text((unlocked and 'OK  ' or '—  ')..a.name,311,y+3,14,unlocked and C.green or C.muted,412)
   text(unlocked and ('Geração '..unlocked.generation..' · '..unlocked.age..' anos') or a.description,311,y+21,12,C.muted,412)
  end
 elseif legacyPage==6 then
  local a=s.ambition; local d=sim.ambitionStatus(s,ambitionChoice)
  local total=a.points; for _,v in ipairs(a.archive) do total=total+v.points end
  text('Pontos de vida: '..a.points..' | Legado: '..total,302,270,14)
  btn(302,305,42,32,'<',function() ambitionChoice=(ambitionChoice-2)%#sim.ambitions+1 end,true)
  text(d.name,350,312,16,C.ink,334,'center')
  btn(690,305,42,32,'>',function() ambitionChoice=ambitionChoice%#sim.ambitions+1 end,true)
  action(302,350,208,a.active==ambitionChoice and 'Ambição ativa' or 'Escolher ambição','ambition_select',ambitionChoice)
  action(520,350,212,'Modo livre','ambition_select',0)
  for i,v in ipairs(d.stages) do
   local y=400+(i-1)*52
   text((v.done and 'OK | ' or '')..v.label,302,y,14,v.done and C.green or C.ink,430)
   text(math.min(v.best,v.target)..' / '..v.target..' | +'..(i*100)..' pontos',302,y+18,12,C.muted,430)
   rect(302,y+36,430,6,C.line,3); rect(302,y+36,430*math.min(1,v.best/v.target),6,C.accent,3)
  end
  text(a.active==0 and 'Sem objetivo ativo.' or 'Ambição atual: '..sim.ambitions[a.active].name,302,576,14,C.muted,430)
  text('As metas são opcionais e não consomem ações.',302,601,12,C.muted,430)
 elseif legacyPage==5 then
  local _,children=sim.family(s)
  text('Criação dos filhos',302,270,16)
  if #children>0 then
   careChoice=math.max(1,math.min(careChoice,#children))
   local n=children[careChoice].person; local idx=children[careChoice].index; local c=sim.childCare(s,idx)
   btn(302,299,42,32,'<',function() careChoice=(careChoice-2)%#children+1 end,true)
   text(n.name..' | '..n.age..' anos',350,306,14,C.ink,334,'center')
   btn(690,299,42,32,'>',function() careChoice=careChoice%#children+1 end,true)
   text('Apoio '..c.support..' | Estudos '..c.learning..' | Bem-estar '..c.wellbeing,302,344,12,C.muted,430)
   bar(302,365,430,'Conflito',c.conflict,C.red)
   action(302,407,208,'Tempo juntos','care_time',idx); action(520,407,212,'Estudos R$ 300','care_study',idx)
   action(302,450,208,'Saúde R$ 250','care_health',idx); action(520,450,212,'Ouvir e dialogar','care_listen',idx)
  else text('Nenhum filho registrado.',302,321,14,C.muted,430) end
  text('Adoção | Reserva familiar: R$ '..sim.adoptionCost,302,508,14)
  for i,label in ipairs({'0–4 anos','5–9 anos','10–15 anos'}) do
   btn(302+(i-1)*145,535,140,32,label,function() adoptChoice=i end,true,adoptChoice==i)
  end
  action(302,577,430,'Acolher uma criança','adopt',adoptChoice)
 else
  text('Geração atual: '..s.generation,302,270,16)
  local history=s.legacy or {}; local pages=math.max(1,math.ceil(#history/5)); historyPage=math.min(historyPage,pages)
  for i=1,5 do
   local h=history[(historyPage-1)*5+i]
   if h then local y=310+(i-1)*48; text(h.name,302,y,14); text(h.age..' anos | herança R$ '..h.estate,302,y+20,12,C.muted,430) end
  end
  if #history==0 then text('A história da família está começando.',302,322,14,C.muted,430) end
  btn(302,575,120,34,'Anterior',function() historyPage=historyPage-1 end,historyPage>1)
  btn(612,575,120,34,'Próximo',function() historyPage=historyPage+1 end,historyPage<pages)
 end
end
local function eventDialog(e)
 -- Remove background hit targets so no actions or resets bypass a pending choice.
 buttons={}
 rect(0,0,W,H,{.10,.14,.20,.65})
 panel(250,96,600,528)
 text('ACONTECIMENTO • '..s.age..' anos',278,119,14,C.accent)
 text(e.title,278,151,24,C.ink,544)
 text(e.description,278,199,16,C.ink,544)
 local y=283
 for i,o in ipairs(e.options) do
  local idx=i
  btn(278,y,544,40,o.label,function()
   local ok,msg=sim.choose(s,idx); notice=msg; if ok then save() end
  end,o.enabled,true)
  text(o.enabled and o.hint or 'Indisponível: saldo ou contato insuficiente.',286,y+45,12,C.muted,528)
  y=y+88
 end
 text('A decisão será salva antes de você avançar.',278,588,12,C.muted,544)
end
local function desktopDraw()
 buttons={}
 rect(0,0,W,H,C.bg); rect(0,0,W,74,C.white); text('Vidas Infinitas',28,19,32,C.ink); text('Uma vida. Inúmeros caminhos.',300,31,14,C.muted)
 text('R$ '..s.money,760,19,24,C.green,310,'right'); text('Saldo disponível',760,48,12,C.muted,310,'right')
 panel(24,92,248,565); avatar.draw(s,42,110,56); text(s.name,109,115,16,C.ink,148); text(s.age..' anos',109,145,14,C.muted)
 text('Geração '..s.generation..' | '..sim.city(s).name,42,185,14,C.muted,210); text('Profissão',42,223,12,C.muted); text(s.economy.retired and 'Aposentado(a)' or (s.job>0 and sim.jobs[s.job].title or (s.age<18 and 'Estudante' or 'Sem emprego')),42,242,16,C.ink,210)
 text('AÇÕES NESTE ANO',42,295,12,C.muted); for i=1,3 do rect(42+(i-1)*68,316,60,9,i<=s.actions and C.accent or C.line,4) end
 text(s.actions..' de 3 disponíveis',42,335,14,C.muted); btn(42,370,212,47,s.alive and 'Avançar um ano' or 'Vida encerrada',function() local ok,msg=sim.advance(s); notice=msg or ''; if ok then save() end end,s.alive,true)
 text(s.alive and 'Use suas ações antes de avançar a idade.' or 'Abra Pessoas e escolha um filho vivo para continuar sua família.',42,435,14,C.muted,212)
 if not s.alive then btn(42,493,212,36,'Escolher herdeiro',function() tab='Pessoas'; local h=sim.heirs(s); selected=h[1] or 1; offset=math.floor((selected-1)/5)*5; socialPage=1 end,#sim.heirs(s)>0,true) end
 btn(42,548,212,36,'Salvar partida',function() if save() then notice='Partida salva.' end end,true); btn(42,593,212,36,'Nova vida',function() tab='Confirmar' end,true)
 panel(284,92,466,565)
 for i,t in ipairs({'Vida','Carreira','Pessoas','Saúde','Finanças','Moradia','Legado'}) do local x=300+(i-1)*63; btn(x,108,60,42,t,function() tab=t end,true,tab==t) end
 if tab=='Vida' then home() elseif tab=='Carreira' then career() elseif tab=='Pessoas' then social() elseif tab=='Saúde' then health() elseif tab=='Finanças' then finance() elseif tab=='Moradia' then residence() elseif tab=='Legado' then legacy() else text('Começar outra vida?',302,190,24); text('A partida atual será substituída. Esta ação não pode ser desfeita.',302,240,16,C.muted,430); btn(302,310,208,42,'Confirmar',newlife,true,true); btn(520,310,212,42,'Cancelar',function() tab='Vida' end,true) end
 panel(762,92,314,565); text('Diário de vida',780,114,24); text('Os acontecimentos mais recentes',780,150,12,C.muted)
 local y=183; for i,e in ipairs(s.log) do local _,lines=fonts[14]:getWrap(e.text,278); local h=#lines*18+39; if y+h>642 then break end; text(e.age..' anos',780,y,12,C.accent); text(e.text,780,y+19,14,C.ink,278); rect(780,y+h-8,278,1,C.line); y=y+h end
 text(notice~='' and notice or 'Alpha 0.20 • visual • Salvamento automático',24,674,14,C.muted,1052)
end
local function shifted(dx,dy,draw)
 local first=#buttons+1
 love.graphics.push(); love.graphics.translate(dx,dy); hoverDx,hoverDy=dx,dy; draw(); hoverDx,hoverDy=0,0; love.graphics.pop()
 for i=first,#buttons do local b=buttons[i]; b.x=b.x+dx; b.y=b.y+dy end
end
local function phoneDraw()
 buttons={}
 rect(0,0,480,800,C.bg); rect(0,0,480,88,C.white)
 avatar.draw(s,14,12,60); text(s.name,84,13,20,C.ink,278)
 text(s.age..' anos | Geração '..s.generation,84,45,14,C.muted,278)
 text('R$ '..s.money,265,65,12,C.green,200,'right')
 for i,label in ipairs({'Conteúdo','Diário','Opções'}) do btn(10+(i-1)*155,96,150,42,label,function() mobileScreen=label end,true,mobileScreen==label) end
 if mobileScreen=='Conteúdo' then
  for i,t in ipairs({'Vida','Carreira','Pessoas','Saúde','Finanças','Moradia','Legado'}) do
   local col=(i-1)%4; local row=math.floor((i-1)/4)
   btn(10+col*116,146+row*42,112,38,t,function() tab=t end,true,tab==t)
  end
  rect(7,232,466,466,C.white,12)
  shifted(-284,62,function()
   if tab=='Vida' then home() elseif tab=='Carreira' then career() elseif tab=='Pessoas' then social() elseif tab=='Saúde' then health() elseif tab=='Finanças' then finance() elseif tab=='Moradia' then residence() elseif tab=='Legado' then legacy() else tab='Vida'; home() end
  end)
 elseif mobileScreen=='Diário' then
  panel(10,150,460,546); text('Diário de vida',24,165,24)
  local y=209
  for _,e in ipairs(s.log) do local _,lines=fonts[14]:getWrap(e.text,430); local h=#lines*18+37; if y+h>686 then break end; text(e.age..' anos',24,y,12,C.accent); text(e.text,24,y+18,14,C.ink,430); y=y+h end
 else
  panel(10,150,460,546); text('Opções da partida',24,171,24)
  btn(24,224,432,46,'Salvar partida',function() if save() then notice='Partida salva.' end end,true)
  btn(24,282,432,46,'Nova vida (confirmar)',function() tab='Confirmar' end,true)
  if tab=='Confirmar' then text('A partida atual será substituída.',24,348,16,C.red,432); btn(24,385,208,44,'Confirmar',function() newlife(); mobileScreen='Conteúdo' end,true); btn(248,385,208,44,'Cancelar',function() tab='Vida' end,true) end
  if not s.alive then btn(24,455,432,46,'Escolher herdeiro',function() local h=sim.heirs(s); selected=h[1] or 1; offset=math.floor((selected-1)/5)*5; socialPage=1; tab='Pessoas'; mobileScreen='Conteúdo' end,#sim.heirs(s)>0) end
 end
 text(notice~='' and notice or (s.actions..' ações disponíveis'),12,704,12,C.muted,456)
 btn(12,746,456,46,s.alive and 'Avançar um ano' or 'Vida encerrada',function() local ok,msg=sim.advance(s); notice=msg or ''; if ok then save() end end,s.alive,true)
end
function love.draw()
 local sw,sh=love.graphics.getDimensions(); mobile=sw/sh<.9
 local vw,vh=mobile and 480 or W,mobile and 800 or H
 scale=math.min(sw/vw,sh/vh); ox=(sw-vw*scale)/2; oy=(sh-vh*scale)/2
 love.graphics.clear(C.bg); love.graphics.push(); love.graphics.translate(ox,oy); love.graphics.scale(scale)
 if mobile then phoneDraw() else desktopDraw() end
 local event=sim.pending(s)
 if event then
  if mobile then
   buttons={}; rect(0,0,480,800,{.10,.14,.20,.72}); panel(10,110,460,580)
   text(event.title,28,134,24,C.ink,424); text(event.description,28,203,16,C.ink,424)
   for i,o in ipairs(event.options) do local idx=i; local y=315+(i-1)*105; btn(28,y,424,48,o.label,function() local ok,msg=sim.choose(s,idx); notice=msg; if ok then save() end end,o.enabled,true); text(o.hint,28,y+53,12,C.muted,424) end
  else eventDialog(event) end
 end
 love.graphics.pop()
end
local function click(x,y) x,y=(x-ox)/scale,(y-oy)/scale; for i=#buttons,1,-1 do local r=buttons[i]; if x>=r.x and x<=r.x+r.w and y>=r.y and y<=r.y+r.h then buttons={}; r.fn(); return end end end
function love.mousepressed(x,y,b,istouch) if b==1 and not istouch then click(x,y) end end
function love.touchpressed(id,x,y) click(x,y) end
