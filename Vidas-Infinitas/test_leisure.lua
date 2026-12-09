local M=require('leisure')
math.randomseed(1501)
local s=M.new(); s.money=10000
assert(not M.available(s,'trip',2))
local price=M.practiceCost(s,1); local balance=s.money
assert(M.act(s,'practice',1)); assert(s.money==balance-price and s.leisure.levels[1]>=8)
s.age=30; s.actions=3; s.leisure.levels[1]=40
assert(M.act(s,'contest',1)); assert(not M.available(s,'contest',1))
local city=s.location.city; local cost=M.travelCost(s,2); balance=s.money
assert(M.act(s,'trip',2)); assert(s.location.city==city and s.money==balance-cost and s.leisure.visits[2]==1)
assert(M.act(s,'outing')); assert(s.actions==0)
local copy=assert(M.decode(M.encode(s))); assert(copy.leisure.visits[2]==1 and copy.leisure.outings==1)
local old=require('civic').new(); assert(M.decode(M.encode(old)).leisure.levels[1]==0)
s.actions=3; s.events.pending={id='course',target=0}; assert(not M.act(s,'practice',2))
print('PASS: hobbies, competitions, travel, action restrictions and migration')
