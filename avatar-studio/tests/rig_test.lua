local P=require("src.pose")
local D=require("src.rig_data")
local function dist(a,b) return math.sqrt((a.x-b.x)^2+(a.y-b.y)^2) end
local n=0
for k,d in pairs(D) do
 n=n+1
 assert(d.rect[1]>=0 and d.rect[2]>=0 and d.rect[1]+d.rect[3]<=2688 and d.rect[2]+d.rect[4]<=1512,k)
 assert(d.root[1]>=d.rect[1] and d.root[1]<=d.rect[1]+d.rect[3],k)
 assert(d.root[2]>=d.rect[2] and d.root[2]<=d.rect[2]+d.rect[4],k)
end
assert(n==21)
for mode=1,#P.names do
 for i=0,120 do
  local p=P.solve(mode,i/60)
  for _,s in ipairs({{"farS","farE",75},{"nearS","nearE",75},{"farE","farW",71},{"nearE","nearW",71},{"farH","farK",95},{"nearH","nearK",95},{"farK","farF",91},{"nearK","nearF",91}}) do
   assert(math.abs(dist(p[s[1]],p[s[2]])-s[3])<1e-7)
  end
  assert(D[p.hand])
 end
end
assert(P.solve(4,0).hand=="wave")
assert(P.solve(5,0).hand=="point")
print("Rig data and 605 poses passed")
