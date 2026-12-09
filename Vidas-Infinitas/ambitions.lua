-- Optional lifetime ambitions. Milestones are awarded once per character.
local base=require('circles')
local M=setmetatable({},{__index=base})
local function count(t) local n=0; for _,v in pairs(t) do if v then n=n+1 end end; return n end
local function children(s) local _,c=base.family(s); local n=0; for _,v in ipairs(c) do if v.person.alive then n=n+1 end end; return n end
local function skills(s) local n=0; for _,v in pairs(s.career.skills) do if v>=60 then n=n+1 end end; return n end
M.ambitions={
 {name='Aprendizado',stages={{label='Concluir ensino médio',target=12,metric=function(s) return s.edu end},{label='Concluir graduação',target=16,metric=function(s) return s.edu end},{label='Dominar 3 habilidades (60+)',target=3,metric=skills}}},
 {name='Patrimônio',stages={{label='Patrimônio de R$ 50 mil',target=50000,metric=base.netWorth},{label='Patrimônio de R$ 250 mil',target=250000,metric=base.netWorth},{label='Patrimônio de R$ 1 milhão',target=1000000,metric=base.netWorth}}},
 {name='Família',stages={{label='Ter um filho vivo',target=1,metric=children},{label='Somar 5 anos de criação',target=5,metric=function(s) local _,c=base.family(s); local n=0; for _,v in ipairs(c) do if v.person.care then n=n+v.person.care.years end end; return n end},{label='Vínculo familiar forte',target=85,metric=function(s) local _,c=base.family(s); local n=0; for _,v in ipairs(c) do if v.person.alive then n=math.max(n,v.person.bond) end end; return n end}}},
 {name='Carreira',stages={{label='Conseguir emprego',target=1,metric=function(s) return s.job>0 and 1 or 0 end},{label='Chegar ao nível 2',target=2,metric=function(s) return s.career.rank end},{label='Chegar ao nível 3',target=3,metric=function(s) return s.career.rank end}}},
 {name='Vida social',stages={{label='Ter 2 amigos no círculo',target=2,metric=function(s) return #s.circles.friends end},{label='Realizar 5 reuniões de clube',target=5,metric=function(s) return s.circles.meetings end},{label='Reputação comunitária 85',target=85,metric=function(s) return s.civic.reputation end}}},
 {name='Reconhecimento',stages={{label='Publicar 3 trabalhos',target=3,metric=function(s) return #s.publicLife.works end},{label='Alcançar 5 mil seguidores',target=5000,metric=function(s) return s.publicLife.followers end},{label='Alcançar fama 80',target=80,metric=function(s) return s.publicLife.fame end}}},
 {name='Exploração e lazer',stages={{label='Visitar 2 cidades',target=2,metric=function(s) return count(s.leisure.visits) end},{label='Vencer 3 competições',target=3,metric=function(s) return s.leisure.wins end},{label='Dominar um hobby (100)',target=100,metric=function(s) local n=0; for _,v in pairs(s.leisure.levels) do n=math.max(n,v) end; return n end}}}
}
local function init(s)
 if not s.ambition then s.ambition={active=0,earned={},best={},points=0,archive={}} end
 return s
end
local function note(s,msg) table.insert(s.log,1,{age=s.age,text=msg}); if #s.log>70 then table.remove(s.log) end end
function M.ambitionStatus(s,id)
 local d=M.ambitions[id]; if not d then return nil end
 local a=s.ambition; local result={name=d.name,stages={},complete=true}
 for i,t in ipairs(d.stages) do
  local k=id..':'..i; local current=math.max(0,math.floor(t.metric(s)))
  local best=math.max(current,a.best[k] or 0)
  local done=a.earned[k]~=nil
  result.stages[i]={label=t.label,target=t.target,current=current,best=best,done=done}
  if not done then result.complete=false end
 end
 return result
end
function M.evaluate(s)
 init(s)
 local a=s.ambition; local d=M.ambitions[a.active]; if not d then return s end
 for i,t in ipairs(d.stages) do
  local k=a.active..':'..i; local current=math.max(0,math.floor(t.metric(s)))
  a.best[k]=math.max(current,a.best[k] or 0)
  if not a.earned[k] and a.best[k]>=t.target then
   a.earned[k]={age=s.age,generation=s.generation}; a.points=a.points+i*100
   note(s,'Marco de vida concluído: '..t.label..' (+'..(i*100)..' pontos).')
  end
 end
 return s
end
function M.new() return init(base.new()) end
function M.decode(raw) local s=base.decode(raw); if s then return init(s) end end
function M.available(s,id,arg)
 if id~='ambition_select' then return base.available(s,id,arg) end
 return s.alive and not s.events.pending and (arg==0 or M.ambitions[arg]~=nil) and s.ambition.active~=arg,'Escolha outra ambição, sem decisões pendentes.'
end
function M.act(s,id,arg)
 if id=='ambition_select' then
  local ok,msg=M.available(s,id,arg); if not ok then return false,msg end
  s.ambition.active=arg; M.evaluate(s)
  msg=arg==0 and 'Modo livre: nenhuma ambição ativa.' or 'Nova ambição: '..M.ambitions[arg].name..'.'; note(s,msg); return true,msg
 end
 local ok,msg=base.act(s,id,arg); if ok then M.evaluate(s) end; return ok,msg
end
function M.advance(s) local ok,msg=base.advance(s); if ok then M.evaluate(s) end; return ok,msg end
function M.choose(s,i) local ok,msg=base.choose(s,i); if ok then M.evaluate(s) end; return ok,msg end
function M.succeed(s,i)
 local a=s.ambition; local name,age,generation=s.name,s.age,s.generation
 local ok,msg=base.succeed(s,i); if not ok then return ok,msg end
 local history=a.archive; history[#history+1]={name=name,age=age,generation=generation,points=a.points,completed=count(a.earned)}
 if #history>100 then table.remove(history,1) end
 s.ambition={active=0,earned={},best={},points=0,archive=history}; return true,msg
end
return M
