local P=require("src.progression")
local a,b=P.new("Jogador"),P.new("NPC")
assert(a.rank=="E" and a.level==1)
for _,p in ipairs({a,b}) do
    P.gain(p,125)
    assert(p.level==3 and p.xp==0)
    assert(p.rank=="E")
    assert(P.evaluate(p)=="D")
    P.act(p,"work")
    assert(p.money==80 and p.xp==20)
    for i=1,11 do P.act(p,"train") end
    assert(p.age==19)
end
assert(a.level==b.level and a.xp==b.xp and a.rank==b.rank)
print("OK: progressao compartilhada, rank separado, trabalho e idade")
