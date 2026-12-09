local S=require("src.skinning")
local P=require("src.pose")
local rest=P.solve(1,0,{-.15,.12,.18,-.10,0,0,0,0})
local pose=P.solve(4,0)
local identity=S.transforms(rest,rest)
local trans=S.transforms(rest,pose)
local uv,indices=S.grid(16,20)
assert(#uv==357 and #indices==1920)
for _,idx in ipairs(indices) do assert(idx>=1 and idx<=#uv) end
for _,kind in ipairs({"top","bottom"}) do
 for _,profile in ipairs({{sleeve=0},{sleeve=1,long=true},{skirt=true}}) do
  for _,q in ipairs(uv) do
   local w=S.weights(kind,q[1],q[2],profile)
   local sum=0
   for _,a in ipairs(w) do assert(a[2]>=0 and a[2]<=1);sum=sum+a[2] end
   assert(math.abs(sum-1)<1e-10)
   local x,y=q[1]*140-70,q[2]*150-400
   local a,b=S.point(x,y,w,identity)
   assert(math.abs(x-a)<1e-8 and math.abs(y-b)<1e-8)
   a,b=S.point(x,y,w,trans)
   assert(a==a and b==b and math.abs(a)<1000 and math.abs(b)<1000)
  end
 end
end
local x,y=S.point(rest.nearE.x,rest.nearE.y,{{"nearUpper",1}},trans)
assert(math.abs(x-pose.nearE.x)<1e-8 and math.abs(y-pose.nearE.y)<1e-8)
print("skinning tests passed")
