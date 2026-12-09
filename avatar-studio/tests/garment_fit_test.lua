local F=require("src.garment_fit")
local top={100,200,90,torso=120}
local full=F.resolve("top",2,top,500)
local crop=F.resolve("top",7,top,500)
assert(full[4]==120 and math.abs(crop[4]-81.6)<1e-8)
assert(full[2]-full[4]/2==crop[2]-crop[4]/2)
local bottom={100,300,100,leg=220}
assert(F.resolve("bottom",3,bottom,500)[4]==220)
assert(F.resolve("bottom",1,bottom,500)[4]<100)
assert(top[4]==nil and bottom[4]==nil)
print("garment fit geometry passed")
