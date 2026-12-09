local sim=require('economy')
local s,tab,selected,notice,offset='','Vida',1,'',0
local buttons,fonts={},{}
local W,H=1100,720
local scale,ox,oy=1,0,0
local C={bg={.94,.95,.97},white={1,1,1},ink={.12,.17,.23},muted={.38,.44,.51},line={.86,.89,.92},accent={.13,.38,.72},pale={.89,.93,.99},green={.13,.57,.39},red={.78,.25,.29},gold={.84,.57,.18}}
local function color(c) love.graphics.setColor(c) end
local function rect(x,y,w,h,c,r) color(c); love.graphics.rectangle('fill',x,y,w,h,r or 0,r or 0) end
local function text(t,x,y,size,c,w,align) love.graphics.setFont(fonts[size] or fonts[14]); color(c or C.ink); if w then love.graphics.printf(tostring(t),x,y,w,align or 'left') else love.graphics.print(tostring(t),x,y) end end
local function save() local ok=love.filesystem.write('life.save',sim.encode(s)); if not ok then notice='Não foi possível salvar.' end return ok end
local function act(id,arg) local ok,msg=sim.act(s,id,arg); notice=msg; if ok then save() end end
local function btn(x,y,w,h,title,fn,enabled,primary)
 if enabled==nil then enabled=true end
 local mx,my=love.mouse.getPosition(); mx,my=(mx-ox)/scale,(my-oy)/scale
 local hover=enabled and mx>=x and mx<=x+w and my>=y and my<=y+h
 rect(x,y,w,h,not enabled and C.line or primary and (hover and {.10,.31,.60} or C.accent) or hover and C.pale or {.96,.97,.98},8)
 text(title,x+8,y+(h-17)/2,14,not enabled and C.muted or primary and C.white or C.ink,w-16,'center')
 if enabled then buttons[#buttons+1]={x=x,y=y,w=w,h=h,fn=fn} end
end
local function action(x,y,w,title,id,arg) local ok,why=sim.available(s,id,arg); btn(x,y,w,36,title,function() act(id,arg) end,ok); return why end
local function panel(x,y,w,h) rect(x,y,w,h,C.white,12) end
local function bar(x,y,w,label,v,c) text(label,x,y,14); text(v..'/100',x,y,12,C.muted,w,'right'); rect(x,y+23,w,8,C.line,4); rect(x,y+23,w*v/100,8,c,4) end
local function newlife() s=sim.new(); tab='Vida'; selected=1; offset=0; notice='Uma nova vida começou.'; save() end
function love.load()
 math.randomseed(os.time()); for _,i in ipairs({12,14,16,20,24,32,44}) do fonts[i]=love.graphics.newFont(i) end
 local saved=love.filesystem.read('life.save'); s=saved and sim.decode(saved) or nil; if not s then newlife() end
end
local function home()
 text('Seu personagem',302,180,24); text('Cada ano traz novas possibilidades.',302,214,14,C.muted)
 local attrs={{'Saúde',s.health,C.green},{'Felicidade',s.happy,C.gold},{'Inteligência',s.intel,C.accent},{'Força',s.strength,C.red},{'Carisma',s.charisma,{.55,.35,.73}}}
 for i,a in ipairs(attrs) do bar(302,253+(i-1)*47,430,a[1],a[2],a[3]) end
 text('Atividades',302,500,20)
 action(302,536,208,'Praticar exercícios','exercise'); action(520,536,212,'Descansar','rest')
 action(302,580,208,'Estudar','study'); action(520,580,212,'Conhecer alguém','meet')
end
local function career()
 text('Estudos e carreira',302,180,24)
 text('Escolaridade: '..s.edu..'/16 anos concluídos',302,218,16)
 action(302,248,208,'Estudar este ano','study'); action(520,248,212,'Trabalho extra','side')
 text('Vagas disponíveis',302,304,20)
 for i,j in ipairs(sim.jobs) do local y=338+(i-1)*43; local ok=sim.available(s,'job',i); text(j.title,302,y+1,14); text('R$ '..j.pay..'/mês  |  '..j.age..'+  |  '..j.edu..' anos de estudo',302,y+19,12,C.muted); btn(630,y,102,34,s.job==i and 'Atual' or 'Assumir',function() act('job',i) end,ok) end
 text('Programador: inteligência mínima de 65.',302,608,12,C.muted)
end
local function social()
 text('Relacionamentos',302,180,24); action(553,176,179,'Conhecer alguém','meet')
 local n=s.npcs[selected] or s.npcs[1]
 text('Contatos ('..#s.npcs..')',302,225,16)
 for i=1,math.min(6,#s.npcs-offset) do local idx=i+offset; local p=s.npcs[idx]; local y=253+(i-1)*48; rect(302,y,208,43,idx==selected and C.pale or {.96,.97,.98},6); text(p.name,310,y+5,14,C.ink,190); text(p.relation..' · '..(p.alive and p.age..' anos' or 'Falecido(a)'),310,y+23,12,C.muted,190); buttons[#buttons+1]={x=302,y=y,w=208,h=43,fn=function() selected=idx end} end
 btn(302,548,100,32,'Anterior',function() offset=math.max(0,offset-6) end,offset>0); btn(410,548,100,32,'Próximo',function() offset=offset+6 end,offset+6<#s.npcs)
 if n then
 text(n.name,525,225,16,C.ink,207); text(n.relation..' • '..n.age..' anos',525,253,14,C.muted,207); text('Personalidade: '..n.personality,525,285,14,C.ink,207); text(n.job,525,325,14,C.muted,207); bar(525,360,207,'Afinidade',n.bond,C.green)
 action(525,409,207,'Passar tempo juntos','talk',selected); action(525,452,207,'Iniciar relacionamento','date',selected); action(525,495,207,'Aumentar a família','child',selected)
 action(525,537,100,'Casar','marry',selected); action(632,537,100,'Separar','breakup',selected)
 local eligible=false; for _,idx in ipairs(sim.heirs(s)) do if idx==selected then eligible=true end end
 btn(525,581,207,36,'Continuar como filho(a)',function() local ok,msg=sim.succeed(s,selected); notice=msg; if ok then tab='Vida'; selected=1; offset=0; save() end end,eligible,true)
 end
end
local function finance()
 local e=s.economy
 text('Finanças e patrimônio',302,180,24)
 text('Patrimônio líquido: R$ '..sim.netWorth(s),302,218,16,C.ink)
 text('Dívida: R$ '..e.debt..' | Juros anuais: 8%',302,244,14,C.muted)
 local keys={'house','car','business'}
 for i,key in ipairs(keys) do
  local a=sim.catalog[key]; local y=278+(i-1)*59
  text(a.label..(e.assets[key] and ' (possui)' or ''),302,y,14)
  text('R$ '..(e.assets[key] and a.resale or a.price)..' | custo/ano R$ '..a.yearly,302,y+20,12,C.muted)
  action(620,y,112,e.assets[key] and 'Vender' or 'Comprar',e.assets[key] and 'sell' or 'buy',key)
 end
 action(302,463,208,'Empréstimo R$ 5.000','loan')
 action(520,463,212,'Pagar até R$ 5.000','repay')
 action(302,507,430,e.retired and 'Aposentado(a)' or 'Solicitar aposentadoria','retire')
 text('Anos trabalhados: '..e.yearsWorked..' / 10 | idade mínima 65',302,550,12,C.muted,430)
 text('Dependentes menores: '..sim.dependents(s)..' | custos adicionais no último ano: R$ '..e.lastCost,302,574,12,C.muted,430)
 text('Resultado empresa: R$ '..e.lastBusiness..' | juros: R$ '..e.lastInterest,302,610,12,C.muted,430)
end
local function health()
 text('Saúde e bem-estar',302,180,24); text('Cuide de você ao longo dos anos.',302,216,14,C.muted)
 bar(302,260,430,'Saúde',s.health,C.green); bar(302,322,430,'Felicidade',s.happy,C.gold); bar(302,384,430,'Força',s.strength,C.red)
 action(302,449,430,'Consulta médica — R$ 150','doctor'); action(302,496,430,'Praticar exercícios','exercise'); action(302,543,430,'Descansar','rest')
end
function love.draw()
 local sw,sh=love.graphics.getDimensions(); scale=math.min(sw/W,sh/H); ox=(sw-W*scale)/2; oy=(sh-H*scale)/2; love.graphics.clear(C.bg); love.graphics.push(); love.graphics.translate(ox,oy); love.graphics.scale(scale); buttons={}
 rect(0,0,W,H,C.bg); rect(0,0,W,74,C.white); text('Vidas Infinitas',28,19,32,C.ink); text('Uma vida. Inúmeros caminhos.',300,31,14,C.muted)
 text('R$ '..s.money,760,19,24,C.green,310,'right'); text('Saldo disponível',760,48,12,C.muted,310,'right')
 panel(24,92,248,565); rect(42,110,56,56,C.pale,12); text(s.name:sub(1,1),42,120,24,C.accent,56,'center'); text(s.name,109,115,16,C.ink,148); text(s.age..' anos',109,145,14,C.muted)
 text('Geração '..s.generation..' | '..s.background,42,185,14,C.muted,210); text('Profissão',42,223,12,C.muted); text(s.economy.retired and 'Aposentado(a)' or (s.job>0 and sim.jobs[s.job].title or (s.age<18 and 'Estudante' or 'Sem emprego')),42,242,16,C.ink,210)
 text('AÇÕES NESTE ANO',42,295,12,C.muted); for i=1,3 do rect(42+(i-1)*68,316,60,9,i<=s.actions and C.accent or C.line,4) end
 text(s.actions..' de 3 disponíveis',42,335,14,C.muted); btn(42,370,212,47,s.alive and 'Avançar um ano' or 'Vida encerrada',function() sim.advance(s); notice=''; save() end,s.alive,true)
 text(s.alive and 'Use suas ações antes de avançar a idade.' or 'Abra Pessoas e escolha um filho vivo para continuar sua família.',42,435,14,C.muted,212)
 if not s.alive then btn(42,493,212,36,'Escolher herdeiro',function() tab='Pessoas'; local h=sim.heirs(s); selected=h[1] or 1; offset=math.floor((selected-1)/6)*6 end,#sim.heirs(s)>0,true) end
 btn(42,548,212,36,'Salvar partida',function() if save() then notice='Partida salva.' end end,true); btn(42,593,212,36,'Nova vida',function() tab='Confirmar' end,true)
 panel(284,92,466,565)
 for i,t in ipairs({'Vida','Carreira','Pessoas','Saúde','Finanças'}) do local x=300+(i-1)*88; btn(x,108,84,42,t,function() tab=t end,true,tab==t) end
 if tab=='Vida' then home() elseif tab=='Carreira' then career() elseif tab=='Pessoas' then social() elseif tab=='Saúde' then health() elseif tab=='Finanças' then finance() else text('Começar outra vida?',302,190,24); text('A partida atual será substituída. Esta ação não pode ser desfeita.',302,240,16,C.muted,430); btn(302,310,208,42,'Confirmar',newlife,true,true); btn(520,310,212,42,'Cancelar',function() tab='Vida' end,true) end
 panel(762,92,314,565); text('Diário de vida',780,114,24); text('Os acontecimentos mais recentes',780,150,12,C.muted)
 local y=183; for i,e in ipairs(s.log) do local _,lines=fonts[14]:getWrap(e.text,278); local h=#lines*18+39; if y+h>642 then break end; text(e.age..' anos',780,y,12,C.accent); text(e.text,780,y+19,14,C.ink,278); rect(780,y+h-8,278,1,C.line); y=y+h end
 text(notice~='' and notice or 'Protótipo 0.3 • Salvamento automático',24,674,14,C.muted,1052)
 love.graphics.pop()
end
function love.mousepressed(x,y,b) if b~=1 then return end; x,y=(x-ox)/scale,(y-oy)/scale; for i=#buttons,1,-1 do local r=buttons[i]; if x>=r.x and x<=r.x+r.w and y>=r.y and y<=r.y+r.h then r.fn(); return end end end
