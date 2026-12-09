-- Linear blend skinning in logical rig coordinates, independent of LOVE.
local S={}
local function clamp(t) return math.max(0,math.min(1,t)) end
local function smooth(a,b,x)
 local t=clamp((x-a)/(b-a))
 return t*t*(3-2*t)
end
local bones={
 torso={"hip"},farUpper={"farS","farE"},nearUpper={"nearS","nearE"},
 farLower={"farE","farW"},nearLower={"nearE","nearW"},
 farThigh={"farH","farK"},nearThigh={"nearH","nearK"},
 farShin={"farK","farF"},nearShin={"nearK","nearF"}
}
function S.weights(kind,u,v,profile)
 local weights={}
 local function add(k,w) if w>0 then weights[#weights+1]={k,w} end end
 if kind=="top" then
  local edge=math.abs(u-.5)
  local sleeve=profile.sleeve or 0
  local side=smooth(.22,.41,edge)*smooth(.04,.20,v)*sleeve
  local lower=profile.long and smooth(.48,.78,v) or 0
  local prefix=u<.5 and "far" or "near"
  add("torso",1-side)
  add(prefix.."Upper",side*(1-lower))
  add(prefix.."Lower",side*lower)
 else
  local leg=smooth(.12,.40,v)
  if profile.skirt then leg=leg*.30 end
  local near=smooth(.44,.56,u)
  local shin=profile.long and smooth(.45,.75,v) or 0
  add("torso",1-leg)
  add("farThigh",leg*(1-near)*(1-shin))
  add("nearThigh",leg*near*(1-shin))
  add("farShin",leg*(1-near)*shin)
  add("nearShin",leg*near*shin)
 end
 return weights
end
function S.transforms(rest,pose)
 local out={}
 for k,b in pairs(bones) do
  local a,c=rest[b[1]],pose[b[1]]
  local cos,sin=1,0
  if b[2] then
   local ae,ce=rest[b[2]],pose[b[2]]
   local ax,ay=ae.x-a.x,ae.y-a.y
   local cx,cy=ce.x-c.x,ce.y-c.y
   local len=math.sqrt((ax*ax+ay*ay)*(cx*cx+cy*cy))
   if len>1e-9 then cos=(ax*cx+ay*cy)/len;sin=(ax*cy-ay*cx)/len end
  end
  out[k]={c=cos,s=sin,x=c.x-cos*a.x+sin*a.y,y=c.y-sin*a.x-cos*a.y}
 end
 return out
end
function S.point(x,y,weights,transforms)
 local ox,oy=0,0
 for _,w in ipairs(weights) do
  local t=transforms[w[1]]
  ox=ox+w[2]*(t.c*x-t.s*y+t.x)
  oy=oy+w[2]*(t.s*x+t.c*y+t.y)
 end
 return ox,oy
end
function S.grid(cols,rows)
 assert(cols>=1 and rows>=1)
 local uv,indices={},{}
 for j=0,rows do for i=0,cols do uv[#uv+1]={i/cols,j/rows} end end
 for j=0,rows-1 do for i=0,cols-1 do
  local a=j*(cols+1)+i+1
  local b=a+1
  local c=a+cols+1
  local d=c+1
  for _,n in ipairs({a,b,c,b,d,c}) do indices[#indices+1]=n end
 end end
 return uv,indices
end
return S
