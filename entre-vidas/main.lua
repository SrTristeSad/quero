local sim=require("sim")
local save=require("save")
local U=require("ui")
local art=require("art")
local s,seq,notice=nil,0,""
local saveError=""
local gender,orientation="Homem",1
local view,selected,property="home",1,1
local detail="profile"
local confirmNew=false
local previousLife=nil
local function beginNew()
 previousLife=s;s=nil;confirmNew=false
end
local nav={{"home","Minha vida"},{"people","Pessoas"},{"social","Vida social"},{"economy","Carreira e dinheiro"},{"city","Cidade e imóveis"},{"family","Família e legado"},{"health","Saúde"},{"profile","Meu perfil"}}
local function money(n) return "R$ "..tostring(n) end
local function persist()
 local ok,n=save.write(love.filesystem,s,seq)
 if ok then seq=n;saveError="" else saveError="Falha ao salvar. Última cópia válida preservada." end
end
local function go(v)
 view=v;U.reset("content");confirmNew=false
end
local function act(id,arg,after)
 local ok,msg,contact=sim.act(s,id,arg)
 notice=msg or (ok and "Escolha registrada." or "Ação indisponível.")
 if ok then if after then after(contact) end;persist() end
end
local function contact(i)
 if i then selected=i end
 detail="profile";go("people")
end
local function nextWeek()
 local ok,msg=sim.advance(s);notice=msg or "Uma nova semana começou."
 if ok then persist();U.reset("journal");if not s.vitals.alive then go("family") end end
end
local function txt(t,x,y,w,kind,tone) return U.text(t,x,y,w,kind,tone) end
local function heading(t,x,y,w,sub)
 y=y+txt(t,x,y,w,"heading")+10
 if sub then y=y+txt(sub,x,y,w,"small","muted")+16 end
 return y
end
local function para(t,x,y,w,tone) return y+txt(t,x,y,w,"body",tone)+12 end
local function btn(t,x,y,w,fn,style,enabled)
 U.button(t,x,y,w,U.mobile and 44 or 40,fn,style,enabled);return y+48
end
local function action(t,id,arg,x,y,w,style,enabled)
 return btn(t,x,y,w,function() act(id,arg) end,style,enabled)
end
local function stats(a,x,y,w)
 for _,v in ipairs(a) do U.bar(v[1],v[2],x,y,w);y=y+43 end
 return y
end
local function journal(t,x,y,w)
 if #t==0 then return para("Nenhum acontecimento.",x,y,w,"muted") end
 for _,entry in ipairs(t) do
  local week,body=entry:match("^Semana (%d+):%s*(.*)$")
  local icon="note"
  if entry:find("rumor",1,true) then icon="rumor" elseif entry:find("romântico",1,true) then icon="heart" elseif entry:find("R$",1,true) then icon="economy" end
  art.icon(icon,x,y+2,18)
  if week then y=y+txt("SEMANA "..week,x+28,y,w-28,"small","muted")+5 end
  y=y+txt(body or entry,x+28,y,w-28,"body")+13;U.rule(x,y-5,w);y=y+7
 end
 return y
end
local function list(t,x,y,w)
 if #t==0 then return para("Nenhum registro.",x,y,w,"muted") end
 for _,line in ipairs(t) do y=para(line,x,y,w);U.rule(x,y-5,w);y=y+7 end
 return y
end
local function choose(t,items,current,fn,x,y,w)
 local label=items[current]
 return btn(t..": "..label,x,y,w,function() fn(current%#items+1) end)
end
local function drawHome(x,y,w)
 y=heading("Sua vida",x,y,w,"Semana "..s.week.." • Geração "..s.legacy.generation)
 art.portrait(s.legacy.name,s.legacy.generation,s.age,x,y,84,s.vitals.alive)
 local ny=para(s.legacy.name,x+98,y,w-98)
 ny=para(s.age.." anos • "..s.orientation,x+98,ny,w-98,"muted")
 y=math.max(y+98,ny)
 y=stats({{"Saúde",s.vitals.health},{"Humor",s.vitals.mood},{"Reputação",s.reputation}},x,y,w)
 y=heading("Situação atual",x,y+8,w)
 y=para("Profissão: "..(sim.jobs[s.finance.job] and sim.jobs[s.finance.job].name or "Sem emprego"),x,y,w)
 y=para("Residência: "..sim.homes[s.city.home].name.." • "..sim.homes[s.city.home].district,x,y,w)
 y=para("Relacionamentos: "..#sim.connections(s,0).."   Filhos: "..#s.children,x,y,w)
 y=btn("Conhecer uma pessoa",x,y,w,function() act("meet",nil,contact) end,"primary",s.energy>0)
 if s.social.event then y=btn("Você tem um convite • Ver detalhes",x,y,w,function() go("social") end,"selected") end
 return y
end
local function drawPeople(x,y,w)
 y=heading("Pessoas",x,y,w,"Selecione um contato para abrir seu perfil.")
 y=btn("Conhecer alguém",x,y,w,function() act("meet",nil,contact) end,"primary",s.energy>0)
 local half=(w-10)/2
 local start=math.floor((selected-1)/6)*6+1
 for i=start,math.min(start+5,#s.people) do
  local idx=i;local n=s.people[i];local col=(i-start)%2
  local px=x+col*(half+10);local py=y+math.floor((i-start)/2)*66
  U.button("",px,py,half,58,function() selected=idx;detail="profile" end,selected==i and "selected" or nil)
  art.portrait(n.name,idx,n.age,px+6,py+7,44,n.vitals.alive)
  local label=half<190 and (n.name:match("^%S+") or n.name) or n.name
  txt(label,px+57,py+8,half-63,"small")
  txt(n.vitals.alive and (n.age.." anos") or "Falecido",px+57,py+35,half-63,"small","muted")
 end
 y=y+math.ceil(math.min(6,#s.people-start+1)/2)*66
 btn("Anterior",x,y,half,function() selected=math.max(1,start-6) end,nil,start>1)
 btn("Próxima",x+half+10,y,half,function() selected=start+6 end,nil,start+6<=#s.people)
 y=y+57
 local n=s.people[selected]
 art.portrait(n.name,selected,n.age,x,y,96,n.vitals.alive)
 local ny=heading(n.name,x+110,y,w-110,n.age.." anos • "..n.relation.." • "..n.personality)
 y=math.max(y+110,ny)
 y=para(sim.status(s,selected),x,y,w)
 y=stats({{"Confiança",n.trust},{"Atração",n.attraction}},x,y,w)
 local labels={{"profile","Perfil"},{"memory","Memórias"},{"tastes","Gostos"}}
 for i,a in ipairs(labels) do local id=a[1];btn(a[2],x+(i-1)*(w+10)/3,y,(w-20)/3,function() detail=id end,detail==id and "selected" or nil) end
 y=y+53
 if detail=="profile" then
  y=para("Profissão: "..sim.npcJob(n),x,y,w)
  y=para("Moradia: "..sim.homes[n.life.home].name.." • "..n.district,x,y,w)
  y=para("Saldo: "..money(n.life.money).."   Dívida: "..money(n.life.debt),x,y,w)
  y=para("Local habitual: "..sim.places[n.life.routine].name.." • Reencontros: "..n.life.encounters,x,y,w)
  y=para(n.vitals.alive and ("Saúde: "..n.vitals.health.." • Humor: "..n.vitals.mood) or ("Falecido na semana "..n.vitals.deathWeek),x,y,w)
 elseif detail=="memory" then
  y=para("Impressão: "..n.social.impression.."/100",x,y,w)
  local lines={};for _,e in ipairs(n.social.memories) do lines[#lines+1]="Semana "..e.week.." • "..sim.memoryKinds[e.kind].label end
  y=list(lines,x,y,w)
 else
  local p=n.preferences
  if p.known then
   y=list({"Hobby: "..p.hobby,"Expectativa: "..p.goal,"Afeto: "..p.style,"Iniciativa: "..p.initiative,"Afinidade: "..sim.preferences.affinity(n,s)},x,y,w)
  else
   y=para("Descubra os gostos deste contato com confiança a partir de 40.",x,y,w,"muted")
   y=action("Conhecer melhor","discover",selected,x,y,w,nil,n.vitals.alive and s.energy>0 and n.trust>=40)
  end
 end
 if not n.vitals.alive then return y end
 y=heading("Interações",x,y+6,w)
 local family=s.legacy.kin[selected]
 local actions={{"Conversar","talk"},{"Ajudar (até R$ 100)","help"},{"Pedir desculpas","apologize"}}
 if not family then
  for _,a in ipairs({{"Flertar","flirt"},{"Convidar para encontro","date"},{"Propor relação aberta","open"},{"Pedir em casamento","marry"},{"Planejar família","family"},{"Encerrar romance","stop"}}) do actions[#actions+1]=a end
 end
 for i,a in ipairs(actions) do
  local col=(i-1)%2;local row=math.floor((i-1)/2)
  action(a[1],a[2],selected,x+col*(half+10),y+row*48,half,a[2]=="stop" and "danger" or nil,s.energy>0 or a[2]=="stop")
 end
 return y+math.ceil(#actions/2)*48
end
local function drawSocial(x,y,w)
 y=heading("Vida social",x,y,w,"Convites e acontecimentos da cidade")
 local e=s.social.event
 if e then
  local spec=sim.eventSpec(e)
  art.portrait(s.people[e.host].name,e.host,s.people[e.host].age,x,y,74,true)
 art.icon(art.eventIcon(e.kind),x+82,y+2,22)
 local ey=heading(spec.title,x+110,y,w-110,money(e.cost).." • Até semana "..e.expires)
 y=math.max(y+86,ey)
  y=para(sim.eventDescription(s,e),x,y,w)
  y=action(spec.accept,"event_accept",nil,x,y,w,"primary",s.energy>0 and s.money>=e.cost)
  y=action(spec.decline,"event_decline",nil,x,y,w)
 else y=para("Nenhum convite no momento.",x,y,w,"muted") end
 y=heading("Rumores",x,y+16,w)
 local lines={};for _,r in ipairs(s.social.rumors) do local count=0;for _ in pairs(r.heard) do count=count+1 end;lines[#lines+1]="Semana "..r.week.." • "..count.." pessoa(s) ouviram." end
 return list(lines,x,y,w)
end
local function drawEconomy(x,y,w)
 local f=s.finance
 y=heading("Carreira e dinheiro",x,y,w,"Experiência: "..f.xp.." XP")
 y=para("Receitas: "..money(f.earned).." • Despesas: "..money(f.spent),x,y,w)
 y=para("Custo básico semanal: "..money(sim.livingCost(s)),x,y,w)
 for i,j in ipairs(sim.jobs) do
  y=action(j.name.." • "..money(j.salary).."/sem • XP "..j.xp,"apply",i,x,y,w,f.job==i and "selected" or nil,s.energy>0 and f.job~=i and f.xp>=j.xp)
 end
 y=y+12
 for _,a in ipairs({{"Trabalho avulso","work"},{"Treinar (R$ 100)","train"},{"Pedir demissão","resign"},{"Pagar dívida","repay"}}) do
  y=action(a[1],a[2],nil,x,y,w,nil,s.energy>0 or a[2]=="repay")
 end
 y=heading("Extrato",x,y+8,w)
 local lines={};for _,e in ipairs(f.history) do lines[#lines+1]="Semana "..e.week.." • "..e.label.." • "..money(e.amount) end
 return list(lines,x,y,w)
end
local function drawCity(x,y,w)
 y=heading("Cidade e imóveis",x,y,w,"Moradia atual: "..sim.homes[s.city.home].name.." • "..money(sim.housingCost(s)).."/sem")
 y=para("Patrimônio imobiliário: "..money(sim.assets(s)),x,y,w)
 for i,h in ipairs(sim.homes) do local idx=i;y=btn(h.name.." • "..h.district..(s.city.owned[i] and " • Próprio" or " • "..money(h.rent).."/sem"),x,y,w,function() property=idx end,property==i and "selected" or nil) end
 local h=sim.homes[property]
 y=para(h.name.." • "..h.rooms.." quarto(s) • Compra "..money(h.price),x,y,w)
 local third=(w-20)/3
 action("Mudar","move",property,x,y,third,nil,s.energy>0 and s.city.home~=property)
 action("Comprar","buyhome",property,x+third+10,y,third,"primary",s.energy>0 and not s.city.owned[property] and s.money>=h.price)
 action("Vender","sellhome",property,x+2*(third+10),y,third,"danger",s.energy>0 and s.city.owned[property] and s.city.home~=property)
 y=heading("Locais sociais",x,y+65,w)
 for i,p in ipairs(sim.places) do local idx=i;y=btn(p.name.." • "..money(p.cost).." • "..#sim.present(s,i).." contato(s)",x,y,w,function() act("visit",idx,contact) end,nil,s.energy>0 and s.money>=p.cost) end
 return y
end
local function drawFamily(x,y,w)
 local net,shares=sim.estate(s)
 y=heading(s.vitals.alive and "Família e legado" or "Fim desta vida",x,y,w,"Geração "..s.legacy.generation.." • Patrimônio líquido "..money(net))
 if not s.vitals.alive then y=para("Você viveu "..s.age.." anos. Escolha um descendente adulto para continuar.",x,y,w) end
 if s.vitals.alive and #s.plans>0 then y=para("Chegada prevista: semana "..s.plans[1].due,x,y,w) end
 for i,c in ipairs(s.children) do
  local idx=i;local age=sim.childAge(s,c)
  y=para(c.name.." • "..age.." anos • Herança "..money(shares[i]).." • Cuidados "..c.care,x,y,w)
  if s.vitals.alive then y=action(s.legacy.will==i and "Herdeiro designado" or "Designar herdeiro","will",i,x,y,w,s.legacy.will==i and "selected" or nil)
  else y=btn("Continuar com "..c.name,x,y,w,function() act("inherit",idx,function() selected=1;go("home") end) end,"primary",age>=18) end
 end
 if #s.children==0 then y=para("Nenhum descendente.",x,y,w,"muted") end
 if s.vitals.alive then y=action("Dividir igualmente","will",0,x,y,w) end
 y=heading("Histórico de gerações",x,y+12,w)
 local lines={};for i=#s.legacy.history,1,-1 do local e=s.legacy.history[i];lines[#lines+1]="Geração "..i.." • "..e.name.." • "..e.age.." anos • "..money(e.net);for _,c in ipairs(e.children) do lines[#lines+1]="    "..c.name.." • "..money(c.share) end end
 return list(lines,x,y,w)
end
local function drawHealth(x,y,w)
 local v=s.vitals
 y=heading("Saúde e bem-estar",x,y,w,v.illness>0 and "Doença ativa • "..v.illness.." semana(s)" or "Sem doença ativa")
 y=stats({{"Saúde",v.health},{"Condicionamento",v.fitness},{"Humor",v.mood},{"Intelecto",v.intellect},{"Carisma",v.charisma}},x,y,w)
 for _,a in ipairs({{"Descansar","rest"},{"Exercitar-se","exercise"},{"Estudar","read"},{"Consulta (R$ 120)","doctor"}}) do y=action(a[1],a[2],nil,x,y,w,nil,s.energy>0) end
 return y
end
local function drawProfile(x,y,w)
 y=heading("Meu perfil",x,y,w,s.legacy.name.." • "..s.orientation)
 local P=sim.preferences
 for _,a in ipairs({{"hobby","Hobby",P.hobbies},{"goal","Expectativa",P.goals},{"style","Afeto",P.styles},{"initiative","Iniciativa",P.initiatives}}) do
  local field,label,items=a[1],a[2],a[3];local index=1
  for i,v in ipairs(items) do if v==s.preferences[field] then index=i;break end end
  y=choose(label,items,index,function(i) act(field,i) end,x,y,w)
 end
 return para("Preferências não restringem a orientação ou as escolhas do personagem.",x,y,w,"muted")
end
local render={home=drawHome,people=drawPeople,social=drawSocial,economy=drawEconomy,city=drawCity,family=drawFamily,health=drawHealth,profile=drawProfile}
function love.load()
 math.randomseed(os.time());U.load()
 s,seq=save.load(love.filesystem)
 if s then notice="Partida recuperada.";if not s.vitals.alive then view="family" end end
end
function love.draw()
 U.begin();local w,h=U.w,U.h
 if not s then
  local width=math.min(420,w-48);local x=(w-width)/2;local y=math.max(30,(h-360)/2)
  U.panel(x-16,y-20,width+32,previousLife and 400 or 350)
  y=heading("Entre Vidas",x,y,width,"Simulador de vida adulta • 0.17")
  y=choose("Gênero",{"Homem","Mulher"},gender=="Homem" and 1 or 2,function(i) gender=i==1 and "Homem" or "Mulher" end,x,y,width)
  y=choose("Orientação",sim.orientations,orientation,function(i) orientation=i end,x,y,width)
  y=btn("Começar aos 18 anos",x,y+12,width,function() s=sim.new(gender,sim.orientations[orientation]);previousLife=nil;selected=1;property=1;detail="profile";go("home");persist() end,"primary")
  if previousLife then y=btn("Voltar à vida anterior",x,y,width,function() s=previousLife;previousLife=nil;go(s.vitals.alive and "home" or "family") end) end
  U.finish();return
 end
 if U.mobile then
  txt("ENTRE VIDAS",14,8,w-28,"heading")
  local cardW=(w-24)/4
  local items={{"Semana",s.week},{"Saldo",money(s.money)},{"Dívida",money(s.finance.debt)},{"Ações",s.energy}}
  for i,a in ipairs(items) do
   local x=12+(i-1)*cardW
   txt(a[1],x,39,cardW-5,"small","muted")
   txt(a[2],x,57,cardW-5,"small")
  end
  local top=82;local bottom=h-196;local ph=bottom-top
  U.panel(8,top,w-16,ph)
  local x=20;local cw=w-44
  local y=U.region("content",x,top+10,cw+4,ph-20)
  if not s.vitals.alive then y=drawFamily(x,y,cw)
  else y=render[view](x,y,cw) end
  y=heading("Diário",x,y+16,cw);y=journal(s.log,x,y,cw)
  U.endRegion(y)
  local labels={"Vida","Pessoas","Social","Carreira","Cidade","Família","Saúde","Perfil"}
  local gap=5;local bw=(w-16-gap*3)/4
  for i,a in ipairs(nav) do
   local id=a[1];local col=(i-1)%4;local row=math.floor((i-1)/4)
   local label=labels[i]..(id=="social" and s.social.event and " !" or "")
   U.button(label,8+col*(bw+gap),bottom+6+row*47,bw,44,function() go(id) end,view==id and "selected" or nil,s.vitals.alive or id=="family",id)
  end
  local half=(w-21)/2
  if confirmNew then
   U.button("Confirmar nova vida",8,bottom+100,half,44,beginNew,"danger")
   U.button("Cancelar",13+half,bottom+100,half,44,function() confirmNew=false end)
  else
   U.button("Avançar semana",8,bottom+100,half,44,nextWeek,"primary",s.vitals.alive)
   U.button("Nova vida",13+half,bottom+100,half,44,function() confirmNew=true end,"danger")
  end
  txt(saveError~="" and saveError or notice,10,bottom+149,w-20,"small",saveError~="" and "danger" or "muted")
  U.finish();return
 end
 txt("ENTRE VIDAS",20,15,220,"heading")
 txt("0.17 • Simulação de vida",20,43,230,"small","muted")
 local sx=270;local sw=(w-sx-20)/4
 local items={{"Semana",s.week},{"Saldo",money(s.money)},{"Dívida",money(s.finance.debt)},{"Ações",s.energy}}
 for i,a in ipairs(items) do local x=sx+(i-1)*sw;txt(a[1],x,12,sw-10,"small","muted");txt(a[2],x,31,sw-10,"heading") end
 local top=79;local bottom=h-48;local ph=bottom-top
 U.panel(16,top,198,ph)
 local yy=top+15
 for _,a in ipairs(nav) do local id=a[1];local title=a[2]..(id=="social" and s.social.event and " (!)" or "")
  U.button(title,27,yy,176,32,function() go(id) end,view==id and "selected" or nil,s.vitals.alive or id=="family",id);yy=yy+38
 end
 yy=btn("Avançar semana",27,yy+5,176,nextWeek,"primary",s.vitals.alive)
 if confirmNew then
  yy=btn("Confirmar nova vida",27,yy,176,beginNew,"danger")
  yy=btn("Cancelar",27,yy,176,function() confirmNew=false end)
 else yy=btn("Nova vida",27,yy,176,function() confirmNew=true end,"danger") end
 local cx=226;local wide=w>=1120;local cw=wide and w-cx-322 or w-cx-16
 U.panel(cx,top,cw,ph)
 local contentX=cx+18;local contentW=cw-36
 local y=U.region("content",contentX,top+16,contentW,ph-32)
 if not s.vitals.alive then y=drawFamily(contentX,y,contentW-10)
 else y=render[view](contentX,y,contentW-10) end
 if not wide then y=heading("Diário",contentX,y+16,contentW-10);y=journal(s.log,contentX,y,contentW-10) end
 U.endRegion(y)
 if wide then
  local dx=cx+cw+12;local dw=w-dx-16
  U.panel(dx,top,dw,ph)
  local dy=U.region("journal",dx+14,top+16,dw-28,ph-32)
  dy=heading("Diário",dx+14,dy,dw-38,"Acontecimentos recentes")
  dy=journal(s.log,dx+14,dy,dw-38);U.endRegion(dy)
 end
 txt(saveError~="" and saveError or notice,18,bottom+8,w-36,"small",saveError~="" and "danger" or "muted")
 U.finish()
end
function love.mousepressed(x,y,b,istouch) if b==1 and not istouch then U.press(x,y) end end
function love.touchpressed(id,x,y) U.touchStart(id,x,y) end
function love.touchmoved(id,x,y) U.touchMove(id,x,y) end
function love.touchreleased(id,x,y) U.touchEnd(id,x,y) end
function love.focus(focused) if not focused then U.touch=nil end end
function love.wheelmoved(_,dy) local x,y=love.mouse.getPosition();U.scroll(x,y,dy) end
function love.keypressed(k) if k=="escape" then confirmNew=false elseif k=="space" and s and s.vitals.alive and not confirmNew then nextWeek() end end
