-- Public careers coexist with ordinary employment. All earnings are fictional.
local base=require('leisure')
local P=require('places')
local M=setmetatable({},{__index=base})
M.publicCareers={
 {name='Artista',hobby=2,skill='creative',work='Obra visual',cost=180,age=14},
 {name='Escritor',hobby=5,skill='intel',work='Livro',cost=100,age=14},
 {name='Músico',hobby=3,skill='creative',work='Álbum',cost=250,age=14},
 {name='Atleta',hobby=1,skill='strength',work='Temporada esportiva',cost=200,age=16},
 {name='Influenciador',hobby=4,skill='communication',work='Série de vídeos',cost=120,age=14}
}
local function clamp(x,a,b) return math.max(a,math.min(b,x)) end
local function init(s)
 if not s.publicLife then s.publicLife={track=0,followers=0,fame=0,reputation=50,works={},nextId=1,lastRelease=-1,lastPublicity=-1,lastIncome=0,totalIncome=0,history={}} end
 return s
end
function M.new() return init(base.new()) end
function M.decode(raw) local s=base.decode(raw); if s then return init(s) end end
function M.publicCost(s,i) local d=M.publicCareers[i]; return d and P.expense(s,d.cost) end
local function note(s,msg)
 local h=s.publicLife.history
 table.insert(h,1,{age=s.age,text=msg}); if #h>12 then table.remove(h) end
 table.insert(s.log,1,{age=s.age,text=msg}); if #s.log>70 then table.remove(s.log) end
end
local function fail(msg) return false,msg end
local function skill(s,d) return (d.skill=='strength' or d.skill=='intel') and s[d.skill] or s.career.skills[d.skill] end
local actions={public_track=true,release=true,publicity=true,sponsor=true}
function M.available(s,id,arg)
 if not actions[id] then return base.available(s,id,arg) end
 if not s.alive or s.events.pending or s.actions<1 then return fail('Requer uma ação livre e nenhuma decisão pendente.') end
 local f=s.publicLife
 if id=='public_track' then
  local d=M.publicCareers[arg]
  if not d or s.age<d.age or f.track==arg then return fail('Escolha outra carreira pública compatível com a idade.') end
  return true
 end
 local d=M.publicCareers[f.track]
 if not d or s.age<d.age then return fail('Escolha uma carreira pública primeiro.') end
 if id=='release' then
  if f.lastRelease==s.social.year or #f.works>=60 or s.money<M.publicCost(s,f.track) or s.wellness.energy<15 then return fail('Limite anual, catálogo cheio, saldo ou energia insuficiente.') end
 elseif id=='publicity' then
  if f.lastPublicity==s.social.year or #f.works==0 or s.money<P.expense(s,150) then return fail('Requer obra publicada, saldo e uma divulgação por ano.') end
 elseif id=='sponsor' then
  if s.age<18 or f.followers<1000 or f.reputation<45 or f.lastSponsor==s.social.year then return fail('Requer 18 anos, mil seguidores, reputação 45 e um contrato por ano.') end
 end
 return true
end
function M.act(s,id,arg)
 if not actions[id] then return base.act(s,id,arg) end
 local ok,msg=M.available(s,id,arg); if not ok then return ok,msg end
 local f=s.publicLife
 if id=='public_track' then
  f.track=arg; msg='Você iniciou uma trajetória pública como '..M.publicCareers[arg].name..'.'
 elseif id=='release' then
  local d=M.publicCareers[f.track]
  s.money=s.money-M.publicCost(s,f.track)
  local quality=clamp(math.floor((skill(s,d)+s.leisure.levels[d.hobby])/2)+math.random(-8,12),5,100)
  local reach=math.floor(quality*math.random(2,8)+f.followers/20)
  f.followers=clamp(f.followers+reach,0,10000000)
  f.fame=clamp(f.fame+math.floor(quality/12)+1,0,100)
  f.reputation=clamp(f.reputation+(quality>=55 and 3 or -1),0,100)
  f.works[#f.works+1]={id=f.nextId,track=f.track,title=d.work..' '..f.nextId,quality=quality,age=s.age,years=0,earned=0}
  f.nextId=f.nextId+1; f.lastRelease=s.social.year
  s.wellness.energy=clamp(s.wellness.energy-15,0,100)
  s.happy=clamp(s.happy+5,0,100)
  msg='Você lançou '..f.works[#f.works].title..' e conquistou '..reach..' novos seguidores.'
 elseif id=='publicity' then
  s.money=s.money-P.expense(s,150)
  local gain=math.floor(80+f.followers/30+s.charisma*3)
  f.followers=clamp(f.followers+gain,0,10000000); f.lastPublicity=s.social.year
  f.fame=clamp(f.fame+2,0,100); msg='Sua divulgação alcançou '..gain..' novos seguidores.'
 else
  local income=math.min(15000,math.floor(f.followers/5)+500)
  s.money=s.money+income; f.totalIncome=f.totalIncome+income; f.lastSponsor=s.social.year
  s.wellness.stress=clamp(s.wellness.stress+8,0,100)
  msg='Você concluiu uma parceria comercial de R$ '..income..'.'
 end
 s.actions=s.actions-1; note(s,msg); base.refresh(s); return true,msg
end
function M.advance(s)
 local ok,msg=base.advance(s); if not ok then return ok,msg end
 local f=s.publicLife; local income=0
 for _,w in ipairs(f.works) do
  w.years=w.years+1
  local yearly=math.max(0,math.floor((w.quality*5+math.min(f.followers,1000000)/100)/(w.years+1)))
  -- A sporting season has no continuing royalty after its first settlement.
  if w.track==4 and w.years>1 then yearly=0 end
  w.earned=w.earned+yearly; income=income+yearly
 end
 f.lastIncome=income; f.totalIncome=f.totalIncome+income; s.money=s.money+income
 if s.alive and #f.works>0 then
  if f.lastRelease<s.social.year-1 and f.lastPublicity<s.social.year-1 then
   f.followers=math.floor(f.followers*97/100); f.fame=clamp(f.fame-2,0,100)
  end
  if income>0 then note(s,'Catálogo e carreira pública renderam R$ '..income..' neste ano.') end
 end
 base.refresh(s); return true,msg
end
function M.succeed(s,i)
 local ok,msg=base.succeed(s,i); if ok then s.publicLife=nil; init(s) end; return ok,msg
end
return M
