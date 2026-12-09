local N=require('population')
local function high(n) return n end
local function low(n) return 1 end
local people={}
for i=1,40 do people[i]={id=i,status='dead'} end
assert(N.living(people)==0)
local old,id=N.visit(people,high)
assert(not old and id==41)
people[id]={id=id,status='away'}
assert(N.visit(people,low)==people[41])
for i=42,80 do people[i]={id=i,status='camp'} end
assert(N.living(people)==40)
old,id=N.visit(people,high)
assert(old==people[41] and id==nil)
people[41].status='dead'
old,id=N.visit(people,high)
assert(old==nil and id==81)
old,id=N.visit(people,high,1)
assert(old==nil and id==nil)
assert(#N.list(people,'dead')==41 and #N.list(people,'living')==39)
assert(#N.list(people,'all')==80)
for i=81,N.MAX_RECORDS do people[i]={id=i,status='dead'} end
old,id=N.visit(people,high)
assert(not old and not id)
assert(N.leader(41,true)==N.COUNCIL and N.leader(41,false)==41)
assert(N.leader(0,true)==0 and N.leader(17,true)==17)
print('PASS: population renewal, stable IDs, active limit, archive and council migration')
