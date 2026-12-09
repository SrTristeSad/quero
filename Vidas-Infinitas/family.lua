-- Family simulation layered over the original engine. IDs survive succession.
local base=require('sim')
local M={jobs=base.jobs,encode=base.encode}
local traits={'health','intel','strength','charisma'}
local function clamp(x) return math.max(0,math.min(100,x)) end
local function chance(p) return math.random()<p end
local function log(s,msg) table.insert(s.log,1,{age=s.age,text=msg}); if #s.log>70 then table.remove(s.log) end end
local function genes(p)
 local g={}; for _,k in ipairs(traits) do g[k]=p[k] or math.random(35,75) end; return g
end
local function init(s)
 if s.generation then return s end
 s.generation=1; s.uid=1; s.nextId=2; s.parents={}; s.genes=genes(s); s.legacy={}; s.married=false; s.mate=0
 for _,n in ipairs(s.npcs) do n.uid=s.nextId; s.nextId=s.nextId+1; n.parents={}; n.genes=genes(n); n.edu=math.min(16,math.max(0,n.age-6)); n.mate=0; n.married=false end
 local mom,dad=s.npcs[1],s.npcs[2]
 if mom and dad and mom.relation=='Mãe' and dad.relation=='Pai' then s.parents={mom.uid,dad.uid}; if mom.alive and dad.alive then mom.mate=dad.uid; dad.mate=mom.uid; mom.married=true; dad.married=true end end
 local partner=s.npcs[s.partner]; if partner and partner.alive then s.mate=partner.uid; partner.mate=s.uid end
 for _,n in ipairs(s.npcs) do if n.relation=='Filho(a)' then n.parents={s.uid} end end
 return s
end
local function find(s,id)
 if id==s.uid then return s end
 for _,n in ipairs(s.npcs) do if n.uid==id then return n end end
end
local function childOf(n,id) for _,p in ipairs(n.parents or {}) do if p==id then return true end end return false end
local function ancestors(s,n,depth,out)
 if not n or depth<0 then return end
 out[n.uid]=true
 for _,id in ipairs(n.parents or {}) do out[id]=true; if depth>0 then ancestors(s,find(s,id),depth-1,out) end end
end
local function related(s,a,b)
 local aa,bb={},{}; ancestors(s,a,1,aa); ancestors(s,b,1,bb)
 for id in pairs(aa) do if bb[id] then return true end end; return false
end
M.areRelated=related
local function inheritGenes(a,b)
 local g={}; for _,k in ipairs(traits) do g[k]=clamp(math.floor((a.genes[k]+b.genes[k])/2)+math.random(-10,10)) end; return g
end
local function assignChild(s,n,a,b)
 n.uid=s.nextId; s.nextId=s.nextId+1; n.parents={a.uid,b.uid}; n.genes=inheritGenes(a,b); n.health=math.max(30,n.genes.health); n.edu=0; n.mate=0; n.married=false
end
function M.new() return init(base.new()) end
function M.decode(raw) local s=base.decode(raw); if s then return init(s) end end
function M.available(s,id,arg)
 if id=='marry' or id=='breakup' then
  local n=s.npcs[arg]; if not s.alive or s.actions<1 or not n or not n.alive or s.partner~=arg then return false,'Escolha seu parceiro atual e tenha uma ação disponível.' end
  if id=='marry' and (s.married or n.bond<85) then return false,'Requer afinidade 85 e não estar casado.' end
  return true
 end
 local ok,msg=base.available(s,id,arg); if not ok then return ok,msg end
 local n=s.npcs[arg or 0]
 if id=='date' and (n.mate~=0 or related(s,s,n)) then return false,'Pessoa comprometida ou familiar.' end
 if id=='child' and #s.npcs>=120 then return false,'Limite de população atingido.' end
 if id=='meet' and #s.npcs>=45 then return false,'Limite de contatos atingido.' end
 return true
end
function M.act(s,id,arg)
 local ok,msg=M.available(s,id,arg); if not ok then return false,msg end
 local n=s.npcs[arg or 0]
 if id=='marry' then s.married=true; n.married=true; s.actions=s.actions-1; msg='Você se casou com '..n.name..'.'; log(s,msg); return true,msg end
 if id=='breakup' then s.married=false; n.married=false; s.mate=0; n.mate=0; s.partner=0; n.relation='Ex-parceria'; s.actions=s.actions-1; msg='Seu relacionamento com '..n.name..' terminou.'; log(s,msg); return true,msg end
 local worked,why=base.act(s,id,arg); if not worked then return worked,why end
 if id=='date' then s.mate=n.uid; n.mate=s.uid
 elseif id=='child' then assignChild(s,s.npcs[#s.npcs],s,n)
 elseif id=='meet' then local p=s.npcs[#s.npcs]; p.uid=s.nextId; s.nextId=s.nextId+1; p.parents={}; p.genes=genes(p); p.edu=math.min(16,math.max(0,p.age-6)); p.mate=0; p.married=false end
 return worked,why
end
function M.advance(s)
 local ok,msg=base.advance(s); if not ok then return ok,msg end
 local count=#s.npcs
 for i=1,count do local n=s.npcs[i]
  if not n.alive then local mate=find(s,n.mate); if mate and mate.mate==n.uid then mate.mate=0; mate.married=false end; n.mate=0; n.married=false
  else
   if n.age>=7 and n.age<=22 and n.edu<16 and chance(n.personality=='Ambiciosa' and .9 or .65) then n.edu=n.edu+1 end
   if not s.npcLifeEnabled and n.age>=18 and n.age<=60 and n.job~='Sem emprego' and n.personality=='Ambiciosa' and chance(.2) then n.money=n.money+1500 end
   if n.mate==0 and n.age>=18 and n.age<=65 and chance(.12) then
    for j=i+1,count do local b=s.npcs[j]; if b.alive and b.mate==0 and b.age>=18 and math.abs(b.age-n.age)<=15 and not related(s,n,b) then
     n.mate=b.uid; b.mate=n.uid; n.married=true; b.married=true; log(s,n.name..' se casou com '..b.name..'.'); break end end
   end
   local b=find(s,n.mate)
   if b and b~=s and b.alive and n.uid<b.uid then
    if chance(.025) then n.mate=0; b.mate=0; n.married=false; b.married=false; log(s,n.name..' e '..b.name..' se separaram.')
    elseif #s.npcs<120 and n.age>=20 and n.age<=42 and b.age>=20 and b.age<=42 and chance(.09) then
     local baby={name='Criança '..s.nextId,relation='Conhecido(a)',age=0,bond=35,personality=({'Reservada','Ambiciosa','Afetuosa','Impulsiva','Tranquila'})[math.random(5)],job='Sem emprego',money=0,alive=true}
     assignChild(s,baby,n,b); if childOf(n,s.uid) or childOf(b,s.uid) then baby.relation='Neto(a)' end; table.insert(s.npcs,baby); log(s,n.name..' e '..b.name..' tiveram um filho.')
    end
   end
  end
 end
 if not s.alive and s.mate~=0 then local mate=find(s,s.mate); if mate and mate.mate==s.uid then mate.mate=0; mate.married=false end; s.mate=0; s.partner=0; s.married=false end
 return ok,msg
end
function M.heirs(s)
 local list={}; if not s.alive then for i,n in ipairs(s.npcs) do if n.alive and n.age<105 and childOf(n,s.uid) then list[#list+1]=i end end end; return list
end
function M.succeed(s,index)
 local heirs=M.heirs(s); local chosen=false; for _,i in ipairs(heirs) do if i==index then chosen=true end end
 if not chosen then return false,'Escolha um filho vivo após o fim da sua vida.' end
 local heir=s.npcs[index]; local oldName,oldId,estate=s.name,s.uid,s.money
 local oldMate=find(s,s.mate); if oldMate and oldMate.mate==oldId then oldMate.mate=0; oldMate.married=false end
 local share=math.floor(estate/#heirs); local remainder=estate-share*#heirs
 for _,i in ipairs(heirs) do s.npcs[i].money=s.npcs[i].money+share+(i==index and remainder or 0) end
 s.legacy[#s.legacy+1]={name=oldName,age=s.age,estate=estate,uid=oldId}
 local dead={uid=oldId,name=oldName,age=s.age,health=s.health,alive=false,money=0,parents=s.parents,genes=s.genes,edu=s.edu,mate=0,married=false,personality='Legado',job='Falecido(a)',bond=85,relation='Pai/Mãe'}
 s.npcs[index]=dead; s.uid=heir.uid; s.name=heir.name; s.age=heir.age; s.money=heir.money; s.health=heir.health; s.happy=65; s.intel=heir.genes.intel; s.strength=heir.genes.strength; s.charisma=heir.genes.charisma; s.genes=heir.genes; s.parents=heir.parents; s.edu=heir.edu; s.alive=true; s.actions=3; s.studied=false; s.job=0; s.partner=0; s.mate=heir.mate; s.married=heir.married; s.generation=s.generation+1; s.background='geração '..s.generation
 for i,j in ipairs(base.jobs) do if j.title==heir.job and s.age>=j.age then s.job=i end end
 for i,n in ipairs(s.npcs) do
  n.relation='Conhecido(a)'; if childOf(s,n.uid) then n.relation='Pai/Mãe' elseif childOf(n,s.uid) then n.relation='Filho(a)' elseif n.uid==s.mate and n.alive then n.relation='Parceria'; s.partner=i elseif related(s,s,n) then n.relation='Familiar' elseif n.alive then n.relation='Amizade' end
 end
 if s.partner==0 then s.mate=0; s.married=false end
 log(s,'Geração '..s.generation..': '..s.name..' continua a história de '..oldName..'. Herança: R$ '..(share+remainder)..'.')
 return true,'Uma nova geração começou.'
end
return M
