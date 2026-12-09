local M=require('civic')
local P=require('places')
local Market=require('market')
math.randomseed(1401)
local r=Market.new(); Market.step(r,1); assert(r.cycle=='Recessão' and r.wage==96 and r.employment==-12)
for i=1,200 do Market.step(r,1) end
assert(r.wage==75 and r.prices==160 and r.employment==-35 and r.safety==25)
local s=M.new(); s.age=30; s.money=5000
assert(M.eventCount>=24)
s.civic.regions[1].wage=110; s.civic.regions[1].prices=120
assert(P.salary(s,1000)==1100 and P.expense(s,1000)==1200)
assert(M.act(s,'volunteer')); assert(s.civic.reputation==55)
s.events.pending={id='found_item',target=0}
assert(M.choose(s,2)); assert(s.civic.reputation==45)
assert(M.advance(s)); assert(M.pending(s).id=='civil_hearing')
s.money=0; local debt=s.economy.debt
assert(M.choose(s,1)); assert(s.civic.violations==1 and s.economy.debt==debt+300)
local copy=assert(M.decode(M.encode(s))); assert(copy.civic.violations==1)
local old=require('npc_life').new(); assert(M.decode(M.encode(old)).civic.regions[1])
print('PASS: regional cycles, prices, reputation, consequences, migration')
