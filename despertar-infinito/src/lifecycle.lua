-- Mortality and estate settlement. No dependency on the presentation layer.
local City=require("src.cities")
local G=require("src.guilds")
local M={}
function M.naturalRisk(p)
 if p.age>=105 then return 10000 end
 if p.age>=95 then return 450 end
 if p.age>=85 then return 160 end
 if p.age>=75 then return 65 end
 if p.age>=65 then return 15 end
 return 0
end
function M.combatRisk(tier)
 return math.min(35,5+3*tier)
end
local function find(people,id)
 for _,p in ipairs(people) do if p.socialId==id and not p.dead and not p.fatalCause then return p end end
end
function M.heir(p,people,minors)
 local best
 for _,id in ipairs(p.childIds or {}) do
  local child=find(people,id) or find(minors or {},id)
  if child and (not best or child.age>best.age or (child.age==best.age and child.socialId<best.socialId)) then best=child end
 end
 return best
end
local function liquidation(catalog,id)
 for _,item in ipairs(catalog) do if item.id==id then return math.floor(item.price*0.5) end end
 return 0
end
function M.transfer(p,heir)
 local net=math.max(0,p.money-(p.debt or 0))
 if heir then
  heir.money=(heir.money or 0)+net
  for _,key in ipairs({"inventory","gear","homes","businesses"}) do heir[key]=heir[key] or {} end
  for name,count in pairs(p.inventory or {}) do heir.inventory[name]=(heir.inventory[name] or 0)+count end
  for id,owned in pairs(p.gear or {}) do if owned then heir.gear[id]=true end end
  for _,key in ipairs({"homes","businesses"}) do
   for city,id in pairs(p[key] or {}) do
    if heir[key][city] then
     heir.money=heir.money+liquidation(key=="homes" and City.homes or City.businesses,id)
    else heir[key][city]=id end
   end
  end
 end
 p.estateNet=net
 p.money=0;p.debt=0;p.inventory={};p.gear={};p.equipment={};p.homes={};p.businesses={}
end
function M.sweep(families,guilds,people,month,rng)
 rng=rng or math.random
 families.archive=families.archive or {}
 local events={}
 -- Mark the complete death cohort before choosing heirs.
 for _,p in ipairs(people) do
  local risk=M.naturalRisk(p)
  if not p.dead and not p.fatalCause and risk>0 and rng(1,10000)<=risk then p.fatalCause="Causas naturais" end
 end
 for _,p in ipairs(people) do
  if not p.dead and p.fatalCause then
   local heir=M.heir(p,people,families.minors)
   local partner=find(people,p.partnerId)
   M.transfer(p,heir or partner)
   if partner then partner.partnerId=nil;partner.romanticStatus="Viuvo";partner.relationshipSince=nil;partner.marriedMonth=nil end
   p.partnerId=nil
   if p.guildId then
    local living={}
    for _,other in ipairs(people) do if not other.dead and not other.fatalCause then living[#living+1]=other end end
    G.leave(guilds,p,living)
   end
   for i=#families.pending,1,-1 do
    for _,id in ipairs(families.pending[i].parents) do
     if id==p.socialId then table.remove(families.pending,i);break end
    end
   end
   p.dead=true;p.deathMonth=month;p.deathCause=p.fatalCause;p.fatalCause=nil
   p.heirId=heir and heir.socialId or (partner and partner.socialId or nil)
   families.archive[#families.archive+1]=p
   events[#events+1]=p.name.." faleceu aos "..p.age.." anos: "..p.deathCause
  end
 end
 return events
end
return M
