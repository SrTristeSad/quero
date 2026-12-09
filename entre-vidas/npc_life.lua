-- Independent NPC economy and weekly routines.
local N={}
local E=require("economy")
local C=require("city")
local function homeOf(district)
 for i,h in ipairs(C.homes) do if h.district==district then return i end end
 return 1
end
function N.init(n,i)
 local home=homeOf(n.district)
 local job=1+((i-1)%#E.jobs)
 local routine=n.place>0 and n.place or ({1,1,4,3})[(i-1)%4+1]
 n.life={job=job,xp=E.jobs[job].xp,money=500+i*350,debt=0,home=home,owned=false,routine=routine,encounters=0}
end
function N.ensure(s)
 for i,n in ipairs(s.people) do if n.life==nil then N.init(n,i) end end
end
function N.job(n) return E.jobs[n.life.job] and E.jobs[n.life.job].name or "Sem emprego" end
function N.property(n) return n.life.owned and C.homes[n.life.home].price or 0 end
function N.present(s,place)
 local out={}
 for i,n in ipairs(s.people) do if n.vitals.alive and n.life.routine==place then out[#out+1]=i end end
 return out
end
function N.week(s,log)
 for _,n in ipairs(s.people) do
  if n.vitals.alive then
  local f=n.life
  local j=E.jobs[f.job]
  if j then
   f.money=f.money+j.salary;f.xp=f.xp+1
   if math.random()<.008 then f.job=0;log(s,n.name.." perdeu o emprego.")
   elseif E.jobs[f.job+1] and f.xp>=E.jobs[f.job+1].xp and math.random()<.05 then
    f.job=f.job+1;log(s,n.name.." passou a trabalhar como "..N.job(n)..".")
   end
  elseif math.random()<.22 then
   f.job=1
   for i=#E.jobs,1,-1 do if f.xp>=E.jobs[i].xp then f.job=i;break end end
   log(s,n.name.." conseguiu emprego como "..N.job(n)..".")
  end
  local h=C.homes[f.home]
  local cost=100+(f.owned and h.upkeep or h.rent)
  local paid=math.min(f.money,cost);f.money=f.money-paid;f.debt=f.debt+cost-paid
  local repayment=math.min(f.debt,math.max(0,f.money-500),200)
  f.money=f.money-repayment;f.debt=f.debt-repayment
  if not f.owned and f.debt==0 and f.money>=h.price+1000 then
   f.money=f.money-h.price;f.owned=true;log(s,n.name.." comprou sua moradia.")
  end
  -- A preferred venue per week, influenced by available money and personality.
  if math.random()<.25 then
   local options={}
   for i,v in ipairs(C.places) do
    if v.cost<=f.money and (v.district==n.district or n.personality=="Sociável" or v.cost==0) then options[#options+1]=i end
   end
   f.routine=options[math.random(#options)]
  end
  end
 end
end
return N
