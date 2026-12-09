local M = {}
local places=require('places')
local first = {'Alexandre','Luan','Dante','Miguel','Theo','Caio','Lia','Helena','Mara','Sofia','Clara','Alice','Nina','Rafael','Ana','Joana'}
local last = {'Silva','Santos','Oliveira','Souza','Lima','Costa','Almeida','Rocha'}
local function pick(t) return t[math.random(#t)] end
local function clamp(n,a,b) return math.max(a,math.min(b,n)) end
local function chance(p) return math.random() < p end
local function name() return pick(first)..' '..pick(last) end
local jobs = {
 {title='Jovem aprendiz',age=14,edu=0,pay=900}, {title='Atendente',age=18,edu=0,pay=1800},
 {title='Auxiliar administrativo',age=18,edu=12,pay=2400}, {title='Técnico',age=18,edu=12,pay=3600},
 {title='Programador',age=18,edu=12,intel=65,pay=5500}, {title='Engenheiro',age=22,edu=16,pay=8500}
}
-- Append new professions; original IDs are stable for existing saves.
jobs[7]={title='Cozinheiro',age=18,edu=9,pay=2600,skill='cooking',level=30}
jobs[8]={title='Designer',age=18,edu=12,pay=4200,skill='creative',level=40}
jobs[9]={title='Professor',age=22,edu=16,pay=4900,skill='communication',level=40}
jobs[10]={title='Analista financeiro',age=22,edu=16,pay=6300,skill='business',level=45}
jobs[11]={title='Enfermeiro',age=22,edu=16,pay=5200,skill='science',level=45}
jobs[12]={title='Desenvolvedor sênior',age=24,edu=12,intel=75,pay=9500,skill='technology',level=75}
M.jobs=jobs
function M.monthlyPay(s)
 local j=jobs[s.job]; if not j then return 0 end
 local rank=s.career and s.career.rank or 1
 return places.salary(s,math.floor(j.pay*(100+25*(rank-1))/100))
end
local function log(s,txt) table.insert(s.log,1,{age=s.age,text=txt}); if #s.log>70 then table.remove(s.log) end end
local function npc(relation,age,bond)
 return {name=name(),relation=relation,age=age,bond=bond,health=math.random(65,100),personality=pick({'Reservada','Ambiciosa','Afetuosa','Impulsiva','Tranquila'}),job='Sem emprego',money=math.random(0,10000),alive=true}
end
function M.new()
 local background=pick({'humilde','de classe média','abastada'})
 local s={version=1,name=name(),age=6,background=background,money=background=='abastada' and 5000 or (background=='humilde' and 50 or 500),health=math.random(75,100),happy=math.random(60,90),intel=math.random(35,65),strength=math.random(25,50),charisma=math.random(30,65),edu=0,job=0,actions=3,studied=false,alive=true,npcs={},log={},partner=0}
 s.npcs[1]=npc('Mãe',math.random(25,40),85); s.npcs[2]=npc('Pai',math.random(25,45),80); s.npcs[3]=npc('Amizade',6,45)
 s.npcs[1].job='Atendente'; s.npcs[2].job='Técnico'
 log(s,'Você nasceu em uma família '..background..'.'); log(s,'Seu primeiro ano na escola está começando.')
 return s
end
local function adjust(s,k,n) s[k]=clamp(s[k]+n,0,100) end
local function spend(s,cost) if s.money<cost then return false end s.money=s.money-cost; return true end
local function fail(msg) return false,msg end
function M.available(s,id,arg)
 if not s.alive then return fail('Esta vida terminou.') end
 if s.actions<=0 then return fail('Avance um ano para recuperar suas ações.') end
 if id=='study' then if s.studied then return fail('Você já estudou neste ano.') end; if s.edu>=16 then return fail('Formação completa.') end; if s.edu>=12 and s.age<18 then return fail('Faculdade disponível aos 18 anos.') end; if s.edu>=12 and s.money<500 then return fail('Você precisa de R$ 500 para estudar.') end
 elseif id=='job' then local j=jobs[arg]; if not j then return fail('Profissão inválida.') end; if s.job==arg then return fail('Você já exerce esta profissão.') end; if s.age<j.age or s.edu<j.edu or s.intel<(j.intel or 0) then return fail('Requisitos de idade, escolaridade ou inteligência não atendidos.') end
 elseif id=='side' then if s.age<14 then return fail('Disponível aos 14 anos.') end
 elseif id=='doctor' then if s.money<150 then return fail('Consulta: R$ 150.') end; if s.health>=100 then return fail('Sua saúde já está excelente.') end
 elseif id=='talk' or id=='date' or id=='child' then local n=s.npcs[arg]; if not n or not n.alive then return fail('Pessoa indisponível.') end
 if id=='date' and (s.age<18 or n.age<18 or n.relation~='Amizade' or n.bond<75 or s.partner~=0) then return fail('Requer dois adultos, afinidade 75 e estar solteiro.') end
 if id=='child' and (s.partner~=arg or s.age<18 or n.age<18 or s.money<2000 or n.bond<75) then return fail('Requer parceiro, afinidade 75 e R$ 2.000.') end
 elseif id=='meet' then if #s.npcs>=45 then return fail('Limite de contatos atingido.') end
 elseif id~='exercise' and id~='rest' then return fail('Ação desconhecida.') end
 return true
end
function M.act(s,id,arg)
 local ok,why=M.available(s,id,arg); if not ok then return false,why end
 local msg
 if id=='study' then if s.edu>=12 then spend(s,500) end; s.studied=true; s.edu=s.edu+1; adjust(s,'intel',math.random(3,7)); msg='Você concluiu mais um ano de estudos.'
 elseif id=='job' then s.job=arg; msg='Você começou a trabalhar como '..jobs[arg].title..'.'
 elseif id=='side' then local earned=math.random(150,550); s.money=s.money+earned; adjust(s,'happy',-4); msg='Um trabalho extra rendeu R$ '..earned..'.'
 elseif id=='exercise' then adjust(s,'strength',math.random(4,8)); adjust(s,'health',math.random(2,5)); msg='Você praticou exercícios.'
 elseif id=='rest' then adjust(s,'happy',math.random(8,15)); adjust(s,'health',3); msg='Você reservou um tempo para descansar.'
 elseif id=='doctor' then spend(s,150); adjust(s,'health',20); msg='Você recebeu atendimento médico.'
 elseif id=='meet' then local n=npc('Amizade',math.max(6,s.age+math.random(-3,3)),math.random(30,50)); table.insert(s.npcs,n); msg='Você conheceu '..n.name..'.'
 elseif id=='talk' then local n=s.npcs[arg]; n.bond=clamp(n.bond+math.random(9,16),0,100); adjust(s,'charisma',2); adjust(s,'happy',4); msg='Você passou um tempo com '..n.name..'.'
 elseif id=='date' then local n=s.npcs[arg]; n.relation='Parceria'; s.partner=arg; adjust(s,'happy',15); msg='Você iniciou um relacionamento com '..n.name..'.'
 elseif id=='child' then local n=npc('Filho(a)',0,85); n.money=0; table.insert(s.npcs,n); spend(s,2000); msg='Sua família cresceu: '..n.name..' chegou à sua vida.' end
 s.actions=s.actions-1; log(s,msg); return true,msg
end
function M.advance(s)
 if not s.alive then return false,'Esta vida terminou.' end
 s.age=s.age+1; s.actions=3; s.studied=false
 if s.job>0 then local j=jobs[s.job]; local income=M.monthlyPay(s)*12; local expenses=places.expense(s,math.floor(j.pay*12*(100+25*((s.career and s.career.rank or 1)-1))*65/10000)); local funds=s.money+income; s.money=math.max(0,funds-expenses); if s.economy and funds<expenses then s.economy.debt=s.economy.debt+expenses-funds end; log(s,'Trabalho: renda anual de R$ '..income..'; despesas de R$ '..expenses..'.')
 elseif s.age>=18 then local required=places.expense(s,1200); local cost=math.min(s.money,required); s.money=s.money-cost; if cost<required then adjust(s,'happy',-5) end
 elseif chance(0.6) then s.money=s.money+100 end
 for i,n in ipairs(s.npcs) do if n.alive then
  n.age=n.age+1; n.bond=clamp(n.bond-math.random(0,3),0,100)
  if n.age>=18 and n.age<65 then
   if n.job=='Sem emprego' and chance(0.45) then n.job=pick({'Atendente','Técnico','Professor','Comerciante'}); log(s,n.name..' começou a trabalhar como '..n.job..'.')
   elseif n.job~='Sem emprego' and chance(0.035) then n.job='Sem emprego'; log(s,n.name..' perdeu o emprego.') end
   if n.job~='Sem emprego' then n.money=n.money+math.random(600,5000) end
  elseif n.age>=65 and n.job~='Aposentado(a)' then n.job='Aposentado(a)'; log(s,n.name..' se aposentou.') end
  if n.age>60 then n.health=clamp(n.health-math.random(0,5),0,100) end
  if n.health<=0 or (n.age>75 and chance(math.min(0.8,(n.age-72)/150))) then n.alive=false; log(s,n.name..' faleceu aos '..n.age..' anos.'); if s.partner==i then s.partner=0 end; adjust(s,'happy',-12) end
 end end
 if s.age>50 then adjust(s,'health',-math.random(0,4)) end
 local roll=math.random(100)
 if roll<=12 then adjust(s,'health',-math.random(5,14)); log(s,'Você enfrentou um problema de saúde.')
 elseif roll<=24 then adjust(s,'happy',8); log(s,'Um acontecimento inesperado alegrou seu ano.')
 elseif roll<=33 and s.age>=18 then local loss=math.min(s.money,math.random(100,900)); s.money=s.money-loss; log(s,'Uma despesa imprevista custou R$ '..loss..'.')
 elseif roll<=45 and s.age>=14 then local gain=math.random(100,600); s.money=s.money+gain; log(s,'Você recebeu R$ '..gain..' inesperadamente.') end
 if s.health<=0 or s.age>=105 or (s.age>=80 and chance((s.age-79)/180)) then s.alive=false; s.actions=0; log(s,'Sua vida chegou ao fim aos '..s.age..' anos.') else log(s,'Você completou '..s.age..' anos.') end
 return true
end
function M.encode(v)
 if type(v)=='table' then local p={'{'}; for k,x in pairs(v) do p[#p+1]='['..M.encode(k)..']='..M.encode(x)..',' end; p[#p+1]='}'; return table.concat(p) end
 if type(v)=='string' then return string.format('%q',v) end
 if type(v)=='boolean' or type(v)=='number' then return tostring(v) end
 error('Tipo inválido')
end
-- Save uses a limited data parser, never executes a save file as Lua code.
function M.decode(str)
 local pos=1
 local function ws() local _,e=str:find('^%s*',pos); pos=(e or pos-1)+1 end
 local function token(c) ws(); assert(str:sub(pos,pos)==c,'token'); pos=pos+1 end
 local parse
 parse=function(depth)
  assert(depth<40,'depth'); ws(); local c=str:sub(pos,pos)
  if c=='{' then local t={}; token('{'); ws(); while str:sub(pos,pos)~='}' do token('['); local k=parse(depth+1); token(']'); token('='); t[k]=parse(depth+1); token(','); ws() end; token('}'); return t
  elseif c=='"' then pos=pos+1; local out={}; while true do local x=str:sub(pos,pos); assert(x~='','string'); pos=pos+1; if x=='"' then break end; if x=='\\' then local y=str:sub(pos,pos); pos=pos+1; local map={n='\n',r='\r',t='\t',['\\']='\\',['"']='"'}; assert(map[y],'escape'); x=map[y] end; out[#out+1]=x end; return table.concat(out)
  elseif str:sub(pos,pos+3)=='true' then pos=pos+4; return true
  elseif str:sub(pos,pos+4)=='false' then pos=pos+5; return false
  else local a,b=str:find('^%-?%d+',pos); assert(a,'number'); local n=tonumber(str:sub(a,b)); pos=b+1; return n end
 end
 local ok,v=pcall(parse,0); if ok and type(v)=='table' and v.version==1 and type(v.npcs)=='table' and type(v.log)=='table' and type(v.age)=='number' and type(v.name)=='string' and type(v.actions)=='number' then return v end
end
return M
