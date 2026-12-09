local sim=require("sim")
local save=require("save")
local seq=0
local saveError=""
local confirmNew=false
local function persist(state)
 local ok,n=save.write(love.filesystem,state,seq)
 if ok then seq=n;saveError="" else saveError="Falha ao salvar; a última cópia válida foi preservada." end
end
local s,selected,gender,orientation,notice=nil,1,"Homem",1,""
local buttons={}
local page,view=1,"people"
local memoryView=false
local profileView=false
local property=1
local f
local function text(v,x,y,w)
 love.graphics.setColor(.12,.16,.21);love.graphics.printf(tostring(v),x,y,w or 450)
end
local function button(x,y,w,label,fn)
 love.graphics.setColor(.86,.90,.96);love.graphics.rectangle("fill",x,y,w,36,6,6)
 text(label,x+8,y+8,w-16)
 buttons[#buttons+1]={x=x,y=y,w=w,fn=fn}
end
function love.load()
 math.randomseed(os.time());f=love.graphics.newFont(15);love.graphics.setFont(f)
 s,seq=save.load(love.filesystem)
 if s then notice="Partida recuperada." end
end
local function action(id)
 local ok,msg=sim.act(s,id,selected);notice=msg or ""
 if ok then persist(s) end
end
function love.draw()
 love.graphics.clear(.96,.96,.98);buttons={}
 local w,h=love.graphics.getDimensions()
 text("ENTRE VIDAS | Protótipo 0.11",24,20,500)
 if not s then
  text("Crie seu personagem adulto",24,70)
  button(24,110,240,"Gênero: "..gender,function() gender=gender=="Homem" and "Mulher" or "Homem" end)
  button(24,160,310,"Orientação: "..sim.orientations[orientation],function() orientation=orientation%#sim.orientations+1 end)
  button(24,215,240,"Começar aos 18 anos",function() s=sim.new(gender,sim.orientations[orientation]);persist(s) end)
  return
 end
 text("Geração "..s.legacy.generation.." | "..s.legacy.name.." | Idade: "..s.age.." | Semana: "..s.week.." | R$ "..s.money.." | Ações: "..s.energy,24,58,w-48)
 text("Reputação: "..s.reputation.." | "..s.orientation.." | Dívida: R$ "..s.finance.debt,24,83,w-48)
 if s.vitals.alive then button(500,14,110,"Meu perfil",function() view=view=="profile" and "people" or "profile" end) end
 if s.vitals.alive then button(768,120,116,s.social.event and "Convite (!)" or "Vida social",function() view=view=="social" and "people" or "social" end) end
 button(w-190,14,166,confirmNew and "Confirmar nova vida?" or "Nova vida",function()
  if confirmNew then s=nil;selected=1;page=1;view="people";confirmNew=false else confirmNew=true end
 end)
 if confirmNew then button(w-290,14,94,"Cancelar",function() confirmNew=false end) end
 button(24,120,116,"Economia",function() view=view=="economy" and "people" or "economy" end)
 button(148,120,116,"Avançar",function() local ok,msg=sim.advance(s);notice=msg or "";if ok then persist(s) end end)
 button(272,120,116,"Conhecer",function()
  local ok,msg=sim.act(s,"meet");notice=msg or ""
  if ok then selected=#s.people;page=math.ceil(selected/5);view="people";persist(s) end
 end)
 button(396,120,116,view=="family" and "Pessoas" or "Família",function() view=view=="family" and "people" or "family" end)
 button(520,120,116,view=="city" and "Pessoas" or "Cidade",function() view=view=="city" and "people" or "city" end)
 button(644,120,116,view=="health" and "Pessoas" or "Saúde",function() view=view=="health" and "people" or "health" end)
 if not s.vitals.alive then
  text("Esta vida chegou ao fim aos "..s.age.." anos.",24,178,460)
  text("Patrimônio imobiliário: R$ "..sim.assets(s).." | Saldo: R$ "..s.money,24,210,460)
  text("Filhos: "..#s.children.." | Dívidas: R$ "..s.finance.debt,24,244,460)
  local net,shares=sim.estate(s)
  text("Herança líquida: R$ "..net..". Escolha um filho adulto.",24,274,460)
  for i,c in ipairs(s.children) do
   local idx=i;local y=302+(i-1)*35
   text(c.name.." | "..sim.childAge(s,c).." anos | R$ "..shares[i],24,y+6,295)
   if sim.childAge(s,c)>=18 then
    button(320,y,145,"Continuar",function()
     local ok,msg=sim.act(s,"inherit",idx);notice=msg or ""
     if ok then selected=1;page=1;view="family";confirmNew=false;persist(s) end
    end)
   end
  end
  if #s.children==0 then text("Sem descendentes; use Nova vida.",24,310,460) end
 elseif view=="profile" then
  text("Minhas preferências",24,178,460)
  text("Gostos pessoais não limitam sua orientação nem suas escolhas.",24,208,460)
  local P=sim.preferences
  local fields={{"hobby","Hobby",P.hobbies},{"goal","Expectativa",P.goals},{"style","Afeto",P.styles},{"initiative","Iniciativa",P.initiatives}}
  for i,item in ipairs(fields) do
   local field,label,list=item[1],item[2],item[3]
   button(24,255+(i-1)*52,440,label..": "..s.preferences[field],function()
    local nextIndex=1
    for j,v in ipairs(list) do if v==s.preferences[field] then nextIndex=j%#list+1;break end end
    local ok,msg=sim.act(s,field,nextIndex);notice=msg or "";if ok then persist(s) end
   end)
  end
  text("Clique nas opções para alterar suas preferências.",24,480,460)
 elseif view=="social" then
  text("Vida social",24,210,460)
  local e=s.social.event
  if e then
   local spec=sim.eventSpec(e)
   text(spec.title.." | R$ "..e.cost.." | Até semana "..e.expires,24,237,460)
   text(sim.eventDescription(s,e),24,262,460)
   button(24,325,215,spec.accept,function() action("event_accept") end)
   button(249,325,215,spec.decline,function() action("event_decline") end)
  else text("Nenhum convite no momento.",24,247,460) end
  text("Rumores ativos: "..#s.social.rumors,24,378,460)
  for i,r in ipairs(s.social.rumors) do
   if i>7 then break end
   local count=0;for _ in pairs(r.heard) do count=count+1 end
   text("Semana "..r.week.." | "..count.." pessoa(s) ouviram",24,404+(i-1)*24,460)
  end
 elseif view=="health" then
  local v=s.vitals
  text("Atributos e bem-estar",24,178,460)
  local attrs={{"Saúde",v.health},{"Condicionamento",v.fitness},{"Humor",v.mood},{"Intelecto",v.intellect},{"Carisma",v.charisma}}
  for i,a in ipairs(attrs) do
   local y=220+(i-1)*42
   text(a[1].." | "..a[2].."/100",24,y,460)
   love.graphics.setColor(.85,.88,.92);love.graphics.rectangle("fill",24,y+22,440,8,3,3)
   love.graphics.setColor(.23,.52,.67);love.graphics.rectangle("fill",24,y+22,440*a[2]/100,8,3,3)
  end
  text(v.illness>0 and "Doença: "..v.illness.." semana(s) de recuperação" or "Sem doença ativa",24,438,460)
  button(24,474,215,"Descansar",function() action("rest") end)
  button(249,474,215,"Exercitar-se",function() action("exercise") end)
  button(24,516,215,"Estudar",function() action("read") end)
  button(249,516,215,"Consulta (R$ 120)",function() action("doctor") end)
 elseif view=="city" then
  local home=sim.homes[s.city.home]
  text("Moradia: "..home.name.." | "..home.district,24,178,460)
  text("Custo semanal: R$ "..sim.housingCost(s).." | Imóveis: R$ "..sim.assets(s),24,200,460)
  for i,h in ipairs(sim.homes) do
   local idx=i
   button(24,230+(i-1)*39,215,(property==i and "> " or "")..h.name,function() property=idx end)
   text(h.district.." | "..(s.city.owned[i] and "Próprio" or "R$ "..h.rent.."/sem"),248,238+(i-1)*39,242)
  end
  local h=sim.homes[property]
  text(h.name.." | "..h.rooms.." quarto(s) | Compra: R$ "..h.price,24,394,460)
  button(24,423,140,"Mudar",function()
   local ok,msg=sim.act(s,"move",property);notice=msg or "";if ok then persist(s) end
  end)
  button(174,423,140,"Comprar",function()
   local ok,msg=sim.act(s,"buyhome",property);notice=msg or "";if ok then persist(s) end
  end)
  button(324,423,140,"Vender",function()
   local ok,msg=sim.act(s,"sellhome",property);notice=msg or "";if ok then persist(s) end
  end)
  text("Locais sociais | Visitas: "..s.city.visits,24,476,460)
  for i,place in ipairs(sim.places) do
   local idx=i
   local col=(i-1)%2;local row=math.floor((i-1)/2)
   button(24+col*230,502+row*39,220,place.name.." R$ "..place.cost.." ("..#sim.present(s,idx).."),function()
    local ok,msg,contact=sim.act(s,"visit",idx);notice=msg or ""
    if ok then selected=contact;page=math.ceil(selected/5);view="people";persist(s) end
   end)
  end
 elseif view=="economy" then
  local fin=s.finance
  text("Carreira | XP: "..fin.xp,24,178,450)
  text("Emprego: "..(sim.jobs[fin.job] and sim.jobs[fin.job].name or "Sem emprego"),24,201,450)
  for i,j in ipairs(sim.jobs) do
   local idx=i
   button(24,230+(i-1)*40,220,j.name,function()
    local ok,msg=sim.act(s,"apply",idx);notice=msg or "";if ok then persist(s) end
   end)
   text("R$ "..j.salary.."/sem | XP "..j.xp,254,238+(i-1)*40,235)
  end
  button(24,440,220,"Trabalho avulso",function() action("work") end)
  button(254,440,220,"Treinar (R$ 100)",function() action("train") end)
  button(24,480,220,"Pedir demissão",function() action("resign") end)
  button(254,480,220,"Pagar dívida",function() action("repay") end)
  text("Receitas: R$ "..fin.earned.." | Despesas: R$ "..fin.spent,24,527,460)
  text("Custo básico semanal: R$ "..sim.livingCost(s)..". Emprego usa uma ação.",24,549,460)
 elseif view=="family" then
  text("Família | "..#s.children.." filho(s) | Geração "..s.legacy.generation,24,180,450)
  if #s.plans>0 then text("Chegada prevista: semana "..s.plans[1].due,24,204,450) end
  local net,shares=sim.estate(s)
  text("Herança estimada: R$ "..net,24,226,450)
  for i,c in ipairs(s.children) do
   local idx=i;local y=248+(i-1)*35
   text(c.name.." | "..sim.childAge(s,c).." anos | R$ "..shares[i],24,y+7,295)
   button(320,y,145,s.legacy.will==i and "Designado" or "Designar",function()
    local ok,msg=sim.act(s,"will",idx);notice=msg or "";if ok then persist(s) end
   end)
  end
  button(24,538,220,"Dividir igualmente",function()
   local ok,msg=sim.act(s,"will",0);notice=msg or "";if ok then persist(s) end
  end)
 else
 text("Pessoas ("..#s.people..")",24,178)
 for i=(page-1)*5+1,math.min(page*5,#s.people) do
  local n=s.people[i];local idx=i
  button(24,208+((i-1)%5)*46,200,n.name..(n.vitals.alive and "" or " (falecido)"),function() selected=idx end)
 end
 button(24,448,95,"Anterior",function() page=math.max(1,page-1) end)
 button(129,448,95,"Próximo",function() page=math.min(math.ceil(#s.people/5),page+1) end)
 text("Página "..page.." de "..math.ceil(#s.people/5),24,492,200)
 local n=s.people[selected]
 text(n.name.." | "..n.age.." anos",246,178,242)
 text(n.relation.." | "..n.personality,246,198,242)
 text(n.district,24,514,210)
 text(sim.npcJob(n),24,534,210)
 text("Local: "..sim.places[n.life.routine].name,24,554,210)
 text("Confiança: "..n.trust.." | Atração: "..n.attraction,246,220,242)
 local status=sim.status(s,selected)
 if #status>75 then status="Vários vínculos; consulte os contatos." end
 text(status,246,242,242)
 button(246,290,220,"Conversar",function() action("talk") end)
 button(246,330,220,"Flertar",function() action("flirt") end)
 button(246,370,220,"Convidar para encontro",function() action("date") end)
 button(246,410,220,"Encerrar romance",function() action("stop") end)
 button(246,450,220,"Propor relação aberta",function() action("open") end)
 button(246,490,220,"Pedir em casamento",function() action("marry") end)
 button(246,530,220,"Planejar família",function() action("family") end)
 end
 if view~="city" then text("Vínculos: "..#sim.connections(s,0),24,577,210) end
 text(notice,24,view=="city" and 625 or 602,450)
 text(saveError~="" and saveError or "Salvamento automático ativo.",24,h-30,w-48)
 local x=500; local y=208
 if view=="people" and s.vitals.alive then
  local n=s.people[selected]
  text("Vida de "..n.name,x,178,w-x-20)
  text("Profissão: "..sim.npcJob(n),x,208,w-x-20)
  text("Saldo: R$ "..n.life.money.." | Dívida: R$ "..n.life.debt,x,232,w-x-20)
  text("Moradia: "..sim.homes[n.life.home].name..(n.life.owned and " (própria)" or " (alugada)"),x,256,w-x-20)
  text("Local habitual: "..sim.places[n.life.routine].name,x,280,w-x-20)
  text("Reencontros: "..n.life.encounters,x,304,w-x-20)
  text(n.vitals.alive and ("Saúde: "..n.vitals.health.." | Humor: "..n.vitals.mood) or "Falecido(a) na semana "..n.vitals.deathWeek,x,328,w-x-20)
  button(x,359,175,"Ajudar (até R$ 100)",function() action("help") end)
  button(x+185,359,175,"Pedir desculpas",function() action("apologize") end)
  button(x,403,175,memoryView and "Ver diário" or "Ver memórias",function() memoryView=not memoryView;profileView=false end)
  text("Impressão: "..n.social.impression.."/100",x+185,414,w-x-200)
  button(x,445,175,profileView and "Ocultar gostos" or "Ver gostos",function() profileView=not profileView;memoryView=false end)
  if profileView and not n.preferences.known and n.vitals.alive then button(x+185,445,175,"Conhecer melhor",function() action("discover") end) end
  text(profileView and "Preferências do contato" or memoryView and "Memórias deste NPC" or "Diário",x,492,w-x-20);y=520
 else text(view=="economy" and "Extrato financeiro" or view=="family" and "Histórico de gerações" or "Diário",x,178,w-x-20) end
 local entries=s.log
 if view=="people" and s.vitals.alive and profileView then
  local n=s.people[selected];local p=n.preferences
  if p.known then entries={"Hobby: "..p.hobby.." | Afinidade: "..sim.preferences.affinity(n,s),"Expectativa: "..p.goal,"Afeto: "..p.style,"Iniciativa: "..p.initiative} else entries={"Converse com o contato e descubra seus gostos quando houver confiança."} end
 end
 if view=="people" and s.vitals.alive and memoryView then
  entries={};for _,e in ipairs(s.people[selected].social.memories) do entries[#entries+1]="Semana "..e.week.." | "..sim.memoryKinds[e.kind].label end
  if #entries==0 then entries={"Nenhuma memória registrada."} end
 end
 if view=="family" then
  entries={};for i=#s.legacy.history,1,-1 do local e=s.legacy.history[i];entries[#entries+1]="Geração "..i.." | "..e.name.." | "..e.age.." anos | Herança R$ "..e.net;for _,c in ipairs(e.children) do entries[#entries+1]="  "..c.name.." | R$ "..c.share end end
  if #entries==0 then entries={"Nenhuma geração anterior."} end
 end
 if view=="economy" then entries={};for _,e in ipairs(s.finance.history) do entries[#entries+1]="Semana "..e.week..": "..e.label.." | "..(e.amount>0 and "+" or "").."R$ "..e.amount end end
 for _,entry in ipairs(entries) do
  if y>h-70 then break end
  local _,lines=f:getWrap(entry,math.max(120,w-x-24));text(entry,x,y,math.max(120,w-x-24));y=y+#lines*18+10
 end
end
function love.mousepressed(x,y,b)
 if b~=1 then return end
 for _,r in ipairs(buttons) do if x>=r.x and x<=r.x+r.w and y>=r.y and y<=r.y+36 then r.fn();return end end
end
