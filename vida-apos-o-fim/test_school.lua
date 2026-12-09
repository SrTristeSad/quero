local S=require('school')
local silent=function() end
local s={day=1,materials=40,settlement={founded=0},school=S.new(),people={},family={children={}}}
s.people[1]={id=1,name='Professor',age=35,status='camp',health=100,job='Professor',skill=2}
s.people[2]={id=2,name='Jovem',age=15,status='camp',health=100,job='Mecânico',skill=1}
s.people[3]={id=3,name='Criança',age=7,status='camp',health=100,job='Agricultor',skill=1}
s.people[4]={id=4,name='Outro adulto',age=40,status='camp',health=100,job='Mecânico',skill=5}
s.family.children[1]={id=1,name='Filho',born=1-10*365,health=100,promoted=0,education=0}
assert(not S.action(s,'build',nil,silent))
s.settlement.founded=1
assert(S.action(s,'build',nil,silent) and S.capacity(s)==4 and s.materials==34)
assert(S.teacher(s).id==1)
assert(not S.action(s,'teacher',2,silent))
assert(S.action(s,'teacher',4,silent) and S.teacher(s).id==4)
assert(S.action(s,'teacher',0,silent) and S.teacher(s).id==1)
assert(S.action(s,'focus',3,silent))
for day=1,84 do
    s.day=day
    S.prepare(s)
    if (day-1)%7<5 then
        assert(S.teach(s,s.people[1]))
        assert(not S.teach(s,s.people[1]))
    else assert(not S.teach(s,s.people[1])) end
    S.daily(s,silent)
end
assert(s.school.days==60 and s.school.knowledge==60)
assert(s.school.students[2].education==71 and s.family.children[1].education==71)
assert(s.school.students[2].tracks[3]==20 and S.preference(s,2,4)==4)
assert(s.school.students[3].tracks[3]==0)
local lines=S.encode(s)
local saved,pos=S.decode(lines,1,s)
assert(saved and pos==#lines+1 and saved.students[2].education==71 and saved.knowledge==60)
s.school=saved
assert(S.action(s,'teacher',4,silent))
s.people[4].health=20
s.day=85; S.prepare(s)
assert(s.school.teacher==0 and s.school.active==1)
assert(not S.decode({'4|0|1|0|0|0|0|0'},1,s))
assert(S.action(s,'build',nil,silent) and S.capacity(s)==8)
assert(S.action(s,'build',nil,silent) and S.capacity(s)==12)
assert(not S.action(s,'build',nil,silent))
print('PASS: school construction, teachers, weekdays, learning, professional training, knowledge and persistence')
