local M=require('enterprise')
math.randomseed(909)
local s=M.new(); assert(not M.act(s,'buy_property',1))
s.age=30; s.money=300000; s.actions=3
assert(M.act(s,'buy','business')); assert(s.enterprise.company)
assert(M.act(s,'hire')); assert(s.enterprise.company.staff==1)
assert(M.act(s,'upgrade')); assert(s.enterprise.company.level==2)
s.actions=3
local price=M.propertyPrice(1,s.location.city,s.location.district)
local balance=s.money
assert(M.act(s,'buy_property',1)); assert(s.money==balance-price)
local a=s.enterprise.properties[1]
assert(M.act(s,'list_property',a.id)); assert(a.listed)
assert(M.act(s,'advertise')); assert(s.enterprise.company.marketing==1)
assert(M.advance(s)); assert(s.enterprise.company.years==1)
assert(s.enterprise.lastRent>=0 and s.enterprise.lastPropertyCost>0)
local copy=M.decode(M.encode(s)); assert(copy.enterprise.properties[1].id==a.id and copy.enterprise.company.staff==1)
if M.pending(s) then for i,o in ipairs(M.pending(s).options) do if o.enabled then assert(M.choose(s,i)); break end end end
local sale=M.new(); sale.age=30; sale.money=100000
assert(M.act(sale,'buy','business')); assert(M.act(sale,'upgrade'))
local beforeSale=M.netWorth(sale); assert(M.resale(sale,'business')==13000)
assert(M.act(sale,'sell','business')); assert(not sale.enterprise.company and M.netWorth(sale)==beforeSale)
local old=require('world').new(); old.economy.assets.business=true
assert(M.decode(M.encode(old)).enterprise.company)
local h=M.new(); h.age=30; h.money=250000; h.npcs[3].age=30; h.npcs[3].bond=95
M.relationship(h,3).trust=95
assert(M.act(h,'date',3)); assert(M.act(h,'child',3)); assert(M.act(h,'buy_property',1))
h.alive=false; h.actions=0
local worth=M.netWorth(h); assert(not M.succeed(h,1) and M.netWorth(h)==worth)
assert(M.succeed(h,4)); assert(h.money==worth and #h.enterprise.properties==0)
print('PASS: enterprise, employees, property, rent, migration and succession')
