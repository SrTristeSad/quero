local C=require('clock')
local function state()
    return {health=100,hunger=100,thirst=100,energy=100,infected=0,dead=0,day=1,hour=8,character={attrs={endurance=3}}}
end
local noop=function() end
local function death(s) s.dead=1 end
local s=state(); s.hunger=4.5; s.thirst=5
assert(C.run(s,4,false,noop,noop,death)==4)
assert(s.health==90 and s.hunger==0 and s.thirst==0 and s.hour==12)
s=state(); s.hour=23; local calls=0
assert(C.run(s,8,false,noop,function(x) calls=calls+1; assert(x.day==2 and x.hour==0) end,death)==8)
assert(calls==1 and s.day==2 and s.hour==7)
s=state(); s.health=3; s.infected=1
assert(C.run(s,8,false,noop,noop,death)==2 and s.dead==1 and s.hour==10)
s=state(); s.health=0
assert(C.run(s,4,true,noop,noop,death)==0 and s.dead==1)
s=state(); s.hour=23
assert(C.run(s,8,false,noop,function(x) x.health=0 end,death)==1 and s.dead==1 and s.day==2)
s=state(); local long=state()
for i=1,8 do C.run(s,1,false,noop,noop,death) end
C.run(long,8,false,noop,noop,death)
for _,k in ipairs({'health','hunger','thirst','energy','hour','day','dead'}) do assert(s[k]==long[k],k) end
print('PASS: hourly depletion, midnight, early death and equivalent time steps')
