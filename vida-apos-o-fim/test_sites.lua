local S=require('sites')
local s={day=1,sites=S.new()}
assert(S.amount(s,1,30)==18)
assert(S.collect(s,1,30)==18 and s.sites[1].stock==0)
assert(S.risk(s,1)==25 and S.collect(s,1,5)==0)
assert(S.risk(s,1)==30)
assert(S.collect(s,2,8,0)==0 and s.sites[2].stock==20)
assert(S.collect(s,2,8,3)==3 and s.sites[2].stock==17)
s.day=2; S.daily(s)
assert(s.sites[1].stock==2 and S.risk(s,1)==28)
s.day=3; S.daily(s)
assert(s.sites[2].stock==19)
for i=1,30 do S.collect(s,3,10) end
assert(S.risk(s,3)==90 and s.sites[3].stock==0)
for day=4,365 do
    s.day=day; S.daily(s)
    for i,d in ipairs(S.defs) do
        local q=s.sites[i]
        assert(q.stock>=0 and q.stock<=d.capacity)
        assert(q.infestation>=d.base and q.infestation<=90)
    end
end
for i,d in ipairs(S.defs) do assert(s.sites[i].stock==d.capacity and S.risk(s,i)==d.base) end
local encoded=S.encode(s.sites)
assert(S.encode(assert(S.decode(encoded)))==encoded)
assert(not S.decode('19|20|20|30|24|35'))
assert(not S.decode('18|19|20|30|24|35'))
assert(not S.decode('18|20|20|30|24|91'))
assert(not S.decode('18||20|20|30|24|35'))
print('PASS: depletion, capacity, risk, recovery, 365 days and persistence')
