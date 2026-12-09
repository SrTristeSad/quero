local P=require("src.progression")
local A=require("src.awakening")
local C=require("src.combat")
local D=require("src.portals")
local function low(a,b) return a end
local function high(a,b) return b end
local w=D.new()
local d=D.spawn(w,low,1)
local p=P.new("Player")
assert(A.learn(p,"Pulso arcano"))
local b=assert(D.start(w,p,d.id))
assert(#b.enemies==d.count+1 and b.enemies[#b.enemies].boss)
local mana=b.mana
assert(C.step(b,"skill",low) and b.mana<mana)
assert(C.step(b,"guard",low) and b.mana<=b.maxMana)
b.mana=0
local turn=b.turn
assert(not C.step(b,"skill",low) and b.turn==turn)
assert(not D.finish(w,b))
assert(C.step(b,"flee",low) and b.status=="fled")
assert(D.finish(w,b) and D.find(w,d.id))
assert(p.money==0 and not D.finish(w,b))
p.strength=200
local win=assert(D.start(w,p,d.id))
assert(C.auto(win,low)=="won")
assert(D.finish(w,win) and not D.find(w,d.id))
local money=p.money
assert(not D.finish(w,win) and p.money==money)
assert(p.abilities["Pulso arcano"].xp>0 or p.abilities["Pulso arcano"].level>1)
local d2=D.spawn(w,low,1)
local healer=P.new("Healer")
assert(A.learn(healer,"Restauracao"))
local heal=assert(D.start(w,healer,d2.id))
heal.hp=10
assert(C.step(heal,"skill",low) and heal.hp>10)
assert(C.step(heal,"flee",high) and heal.status=="active")
print("OK: turn combat, mana, guard, heal, flee, boss and reward idempotency")
