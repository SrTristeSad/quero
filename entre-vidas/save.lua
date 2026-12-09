-- Data-only save format. No load/loadstring or executable save content.
local S={}
local city=require("city")
local life=require("npc_life")
local health=require("health")
local legacy=require("legacy")
local social=require("social")
local events=require("events")
local preferences=require("preferences")
local MAX=1024*1024
local function encode(v,depth)
 assert(depth<20,"depth")
 local t=type(v)
 if t=="boolean" then return v and "T" or "F" end
 if t=="number" then assert(v==math.floor(v) and math.abs(v)<1e12);return "N"..string.format("%.0f",v)..";" end
 if t=="string" then return "S"..#v..":"..v end
 assert(t=="table","type")
 local out={"{"}
 for k,x in pairs(v) do
  assert(type(k)=="string" or type(k)=="number")
  out[#out+1]=encode(k,depth+1);out[#out+1]=encode(x,depth+1)
 end
 out[#out+1]="}";return table.concat(out)
end
function S.pack(state,seq) return "EV1:"..encode({state=state,seq=seq},0) end
local function decode(raw)
 assert(type(raw)=="string" and #raw<=MAX and raw:sub(1,4)=="EV1:")
 local pos,nodes=5,0
 local function read(depth)
  nodes=nodes+1;assert(depth<20 and nodes<50000)
  local t=raw:sub(pos,pos);pos=pos+1
  if t=="T" then return true elseif t=="F" then return false
  elseif t=="N" then
   local a,b=raw:find("^%-?%d+;",pos);assert(a)
   local n=tonumber(raw:sub(a,b-1));assert(n and math.abs(n)<1e12);pos=b+1;return n
  elseif t=="S" then
   local a,b=raw:find("^%d+:",pos);assert(a)
   local n=tonumber(raw:sub(a,b-1));assert(n and n<=MAX and b+n<=#raw)
   pos=b+n+1;return raw:sub(b+1,b+n)
  elseif t=="{" then
   local v={}
   while raw:sub(pos,pos)~="}" do
    local k=read(depth+1);assert(type(k)=="string" or type(k)=="number");assert(v[k]==nil)
    v[k]=read(depth+1)
   end
   pos=pos+1;return v
  end
  error("invalid token")
 end
 local v=read(0);assert(pos==#raw+1);return v
end
local function integer(v,lo,hi) return type(v)=="number" and v==math.floor(v) and v>=lo and v<=hi end
local function array(v,max)
 if type(v)~="table" or #v>max then return false end
 for k in pairs(v) do if not integer(k,1,#v) then return false end end
 for i=1,#v do if v[i]==nil then return false end end
 return true
end
local function validate(s)
 if type(s)~="table" or not integer(s.age,18,100000) or not integer(s.week,1,5000000) or not integer(s.money,0,1e11) or not integer(s.energy,0,3) or not integer(s.reputation,0,100) or type(s.gender)~="string" or type(s.orientation)~="string" then return false end
 if not array(s.people,120) or #s.people<4 or not array(s.links,300) or not array(s.children,8) or not array(s.plans,1) or not array(s.log,60) then return false end
 for _,n in ipairs(s.people) do
  if type(n)~="table" or not integer(n.age,18,100000) or type(n.interest)~="boolean" then return false end
  for _,k in ipairs({"name","gender","relation","orientation","personality"}) do if type(n[k])~="string" then return false end end
  for _,k in ipairs({"curiosity","trust","attraction","loyalty","jealousy","boundary","openness","cooldown","familyDesire","marriageDesire"}) do if not integer(n[k],0,100) then return false end end
 end
 local seen={}
 for _,r in ipairs(s.links) do
  if type(r)~="table" or not integer(r.a,0,#s.people) or not integer(r.b,0,#s.people) or r.a==r.b or not integer(r.quality,0,100) or not integer(r.since,1,s.week) or type(r.secret)~="boolean" or (r.agreement~="open" and r.agreement~="exclusive") or (r.kind~="Namoro" and r.kind~="Casamento") then return false end
  local k=math.min(r.a,r.b)..":"..math.max(r.a,r.b);if seen[k] then return false end;seen[k]=true
 end
 for i,c in ipairs(s.children) do
  if type(c)~="table" or c.id~=i or type(c.name)~="string" or type(c.gender)~="string" or not integer(c.born,1,s.week) or not integer(c.care,0,100) or not array(c.parents,2) or c.parents[1]~=0 or not integer(c.parents[2],1,#s.people) then return false end
 end
 for _,p in ipairs(s.plans) do if type(p)~="table" or not integer(p.partner,1,#s.people) or not integer(p.due,s.week+1,s.week+4) then return false end end
 for _,v in ipairs(s.log) do if type(v)~="string" then return false end end
 local f=s.finance
 if type(f)~="table" or not integer(f.job,0,5) or not integer(f.xp,0,1e11) or not integer(f.debt,0,1e11) or not integer(f.earned,0,1e11) or not integer(f.spent,0,1e11) or not array(f.history,30) then return false end
 for _,e in ipairs(f.history) do if type(e)~="table" or type(e.label)~="string" or not integer(e.week,1,s.week) or not integer(e.amount,-1e11,1e11) then return false end end
 return true
end
local function unpackValidated(raw)
 local ok,v=pcall(decode,raw)
 if not ok or type(v)~="table" or not integer(v.seq,1,1e11) or not validate(v.state) then return nil end
 -- Older 0.4 saves have no city data; preserve their financial and social state.
 local state=v.state
 if state.city==nil then city.init(state) end
 local c=state.city
 if type(c)~="table" or not integer(c.home,1,#city.homes) or not array(c.owned,#city.homes) or #c.owned~=#city.homes or not integer(c.visits,0,1e11) or not integer(c.lastPlace,0,#city.places) then return nil end
 for _,owned in ipairs(c.owned) do if type(owned)~="boolean" then return nil end end
 for _,person in ipairs(state.people) do
  if type(person.district)~="string" or not integer(person.place,0,#city.places) then return nil end
 end
 life.ensure(state)
 for _,person in ipairs(state.people) do
  local f=person.life
  if type(f)~="table" or not integer(f.job,0,5) or not integer(f.xp,0,1e11) or not integer(f.money,0,1e11) or not integer(f.debt,0,1e11) or not integer(f.home,1,#city.homes) or type(f.owned)~="boolean" or not integer(f.routine,1,#city.places) or not integer(f.encounters,0,1e11) then return nil end
 end
 health.ensure(state)
 local function validVitals(a)
  local h=a.vitals
  if type(h)~="table" or type(h.alive)~="boolean" or not integer(h.deathWeek,0,state.week) or not integer(h.illness,0,2) then return false end
  for _,k in ipairs({"health","fitness","mood","intellect","charisma"}) do if not integer(h[k],0,100) then return false end end
  if h.alive then return h.deathWeek==0 and h.health>0 end
  return h.deathWeek>0 and h.health==0
 end
 if not validVitals(state) or (not state.vitals.alive and state.energy~=0) then return nil end
 for _,person in ipairs(state.people) do if not validVitals(person) then return nil end end
 for _,r in ipairs(state.links) do
  local a=r.a==0 and state or state.people[r.a]
  local b=r.b==0 and state or state.people[r.b]
  if not a.vitals.alive or not b.vitals.alive then return nil end
 end
 legacy.ensure(state)
 local l=state.legacy
 if type(l)~="table" or not integer(l.generation,1,51) or type(l.name)~="string" or not integer(l.will,0,#state.children) or not integer(l.birthWeek,-5000000,state.week) or not array(l.history,50) or #l.history~=l.generation-1 or type(l.kin)~="table" then return nil end
 for k,v in pairs(l.kin) do if not integer(k,1,#state.people) or v~=true then return nil end end
 for _,c in ipairs(state.children) do
  if type(c.profile)~="table" then return nil end
  for _,k in ipairs({"fitness","intellect","charisma"}) do if not integer(c.profile[k],0,100) then return nil end end
 end
 for _,entry in ipairs(l.history) do
  if type(entry)~="table" or type(entry.name)~="string" or not integer(entry.age,18,100000) or not integer(entry.week,1,state.week) or not integer(entry.net,0,1e11+300000) or not array(entry.children,8) or not integer(entry.heir,1,#entry.children) then return nil end
  local sum=0
  for _,child in ipairs(entry.children) do
   if type(child)~="table" or type(child.name)~="string" or not integer(child.age,0,100000) or not integer(child.share,0,entry.net) or not integer(child.parent,1,#state.people) then return nil end
   sum=sum+child.share
  end
  if sum~=entry.net or entry.children[entry.heir].age<18 then return nil end
 end
 for _,r in ipairs(state.links) do
  if (r.a==0 and l.kin[r.b]) or (r.b==0 and l.kin[r.a]) then return nil end
 end
 social.ensure(state)
 local a=state.social
 if type(a)~="table" or not array(a.rumors,12) or not integer(a.nextId,1,1e11) then return nil end
 local ids={}
 for _,r in ipairs(a.rumors) do
  if type(r)~="table" or not integer(r.id,1,a.nextId-1) or ids[r.id] or not integer(r.week,1,state.week) or not integer(r.source,1,#state.people) or type(r.heard)~="table" then return nil end
  ids[r.id]=true
  for k,v in pairs(r.heard) do if not integer(k,1,#state.people) or v~=true then return nil end end
  if not r.heard[r.source] then return nil end
 end
 if a.event~=false then
  local e=a.event
  if type(e)~="table" or not integer(e.host,1,#state.people) or (e.kind~=nil and type(e.kind)~="string") or not events.spec(e) or e.cost~=events.spec(e).cost or not integer(e.expires,1,state.week+2) then return nil end
 end
 for _,n in ipairs(state.people) do
  local m=n.social
  if type(m)~="table" or not integer(m.impression,-100,100) or not integer(m.apologyWeek,0,state.week) or not array(m.memories,16) then return nil end
  for _,e in ipairs(m.memories) do
   if type(e)~="table" or not integer(e.week,1,state.week) or type(e.kind)~="string" or not social.kinds[e.kind] then return nil end
  end
 end
 preferences.ensure(state)
 if not preferences.valid(state.preferences) or not state.preferences.known then return nil end
 for _,n in ipairs(state.people) do if not preferences.valid(n.preferences) then return nil end end
 return state,v.seq
end
function S.unpack(raw)
 local ok,state,seq=pcall(unpackValidated,raw)
 if ok then return state,seq end
 return nil
end
local function readSlot(fs,path)
 local ok,raw=pcall(fs.read,path)
 if ok then return raw end
 return nil
end
function S.load(fs)
 local best,seq=nil,0
 for _,path in ipairs({"life-a.sav","life-b.sav"}) do
  local raw=readSlot(fs,path)
  local state,n=S.unpack(raw)
  if state and n>seq then best,seq=state,n end
 end
 return best,seq
end
function S.write(fs,state,seq)
 local nextSeq=seq+1
 local ok,data=pcall(S.pack,state,nextSeq)
 if not ok then return false,seq end
 if not S.unpack(data) then return false,seq end
 local path=nextSeq%2==1 and "life-a.sav" or "life-b.sav"
 local wrote,result=pcall(fs.write,path,data)
 if not wrote or not result then return false,seq end
 local saved,n=S.unpack(readSlot(fs,path))
 if not saved or n~=nextSeq then return false,seq end
 return true,nextSeq
end
return S
