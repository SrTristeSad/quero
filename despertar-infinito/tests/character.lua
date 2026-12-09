local C=require("src.character")
local D=require("src.dashboard")
local interests={"Arte","Tecnologia","Comercio"}
local d=C.draft()
assert(not C.validate(d,interests))
d.name="  Alex  "
local p=assert(C.validate(d,interests))
assert(p.name=="Alex" and p.cityId==1 and #p.interests==2)
d.interest2=1;assert(not C.validate(d,interests))
d.interest2=2;d.cityId=4;assert(not C.validate(d,interests))
assert(C.cycle(C.genders,C.genders[1],-1)==C.genders[#C.genders])
local j={}
assert(C.record(j,0,"A","Vida","Inicio"))
assert(not C.record(j,0,"A","Vida","Inicio"))
for i=1,200 do C.record(j,i,"A","Vida","Evento") end
assert(#j==150 and j[1].month==51 and j[150].month==200)
for _,w in ipairs({960,1020,1600}) do
 local l=D.layout(w)
 assert(l.center.w>0 and l.right.x+l.right.w<=w)
 assert(#l.buttons==16)
 for _,b in ipairs(l.buttons) do assert(D.inside(b,b.x,b.y) and not D.inside(b,b.x+b.w,b.y));assert(b.y+b.h<=645) end
end
print("OK: character validation, journal bounds and dashboard hit regions")
