-- Bounded fictional regional cycles, using integers for save compatibility.
local M={}
local function clamp(x,a,b) return math.max(a,math.min(b,x)) end
function M.new()
 return {wage=100,prices=100,employment=0,safety=75,cycle='Estável',inflation=0}
end
function M.step(r,roll)
 local old=r.prices
 if roll<=12 then
  r.cycle='Recessão'; r.employment=clamp(r.employment-12,-35,25); r.wage=clamp(r.wage-4,75,135); r.prices=clamp(r.prices+3,85,160); r.safety=clamp(r.safety-4,25,95)
 elseif roll<=24 then
  r.cycle='Expansão'; r.employment=clamp(r.employment+10,-35,25); r.wage=clamp(r.wage+4,75,135); r.prices=clamp(r.prices+2,85,160); r.safety=clamp(r.safety+3,25,95)
 elseif roll<=33 then
  r.cycle='Pressão de preços'; r.prices=clamp(r.prices+8,85,160); r.employment=clamp(r.employment-3,-35,25)
 elseif roll<=39 then
  r.cycle='Melhoria dos serviços'; r.safety=clamp(r.safety+8,25,95); r.employment=clamp(r.employment+3,-35,25)
 else
  r.cycle='Estável'; r.employment=r.employment>0 and r.employment-1 or math.min(0,r.employment+1)
  r.wage=r.wage>100 and r.wage-1 or math.min(100,r.wage+1)
  r.prices=clamp(r.prices+(r.prices>110 and -1 or 1),85,160)
  r.safety=clamp(r.safety+(r.safety<75 and 1 or r.safety>75 and -1 or 0),25,95)
 end
 r.inflation=math.floor((r.prices-old)*100/old)
 return r
end
return M
