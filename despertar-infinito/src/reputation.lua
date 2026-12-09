-- Public reputation is independent of combat power and official rank.
local M={}
function M.init(p)
 p.reputation=p.reputation or {fame=0,trust=0,localScores={},clears=0,contracts=0,failures=0}
 return p.reputation
end
local function clamp(n,min,max) return math.max(min,math.min(max,n)) end
function M.change(p,cityId,fame,trust)
 local r=M.init(p)
 r.fame=math.max(0,r.fame+fame)
 r.trust=clamp(r.trust+trust,-100,100)
 if cityId then r.localScores[cityId]=clamp((r.localScores[cityId] or 0)+trust,-100,100) end
end
function M.label(p)
 local r=M.init(p)
 if r.trust<=-40 then return "Malvisto" end
 if r.fame>=300 then return "Celebridade" end
 if r.fame>=100 then return "Renomado" end
 if r.fame>=30 then return "Reconhecido" end
 return "Pouco conhecido"
end
function M.portal(world,portal,members)
 world.guildPrestige=world.guildPrestige or {}
 local credited={}
 for _,p in ipairs(members) do
  local r=M.init(p)
  r.clears=r.clears+1
  M.change(p,portal.cityId,portal.tier*8,portal.tier*3)
  if p.guildId and not credited[p.guildId] then
   credited[p.guildId]=true
   local g=world.guildPrestige[p.guildId] or {points=0,clears=0}
   world.guildPrestige[p.guildId]=g
   g.points=g.points+portal.tier*10;g.clears=g.clears+1
  end
 end
end
function M.contract(p,c)
 local r=M.init(p);r.contracts=r.contracts+1
 M.change(p,c.cityId,c.kind=="portal" and 6 or 2,4)
end
function M.failure(p,c)
 local r=M.init(p);r.failures=r.failures+1
 M.change(p,c.cityId,0,-4)
end
local function sort(rows)
 table.sort(rows,function(a,b)
  if a.score~=b.score then return a.score>b.score end
  return a.id<b.id
 end)
 return rows
end
function M.hunters(people,mode)
 local rows={}
 for _,p in ipairs(people) do
  if p.awakened and p.rank and not p.dead and not p.fatalCause and p.socialId then
   local r=M.init(p)
   local score=mode=="power" and (p.strength+p.mana+p.endurance) or r.fame
   rows[#rows+1]={id=p.socialId,name=p.name,score=score,rank=p.rank,level=p.level,clears=r.clears,trust=r.trust}
  end
 end
 return sort(rows)
end
function M.guilds(world,guilds,people)
 local rows={}
 for _,g in ipairs(guilds.list) do
  local history=(world.guildPrestige or {})[g.id] or {points=0,clears=0}
  local count,power=0,0
  for _,p in ipairs(people) do
   if p.guildId==g.id and not p.dead and not p.fatalCause then
    count=count+1;power=power+p.strength+p.mana+p.endurance
   end
  end
  rows[#rows+1]={id=g.id,name=g.name,score=history.points,clears=history.clears,members=count,power=power}
 end
 return sort(rows)
end
return M
