-- Pure Lua pose solver. Coordinates are logical pixels at 520px avatar height.
local P={}
P.names={"Parado","Andando","Correndo","Acenando","Apontando"}
local sin,cos,pi=math.sin,math.cos,math.pi
local function link(root,length,angle)
 return {x=root.x+sin(angle)*length,y=root.y+cos(angle)*length}
end
local function joint(x,y) return {x=x,y=y} end
function P.solve(mode,t,custom)
 t=t or 0
 local phase=t*(mode==3 and 12 or 7)
 local stride=mode==2 and .48 or mode==3 and .88 or 0
 local swing=sin(phase)*stride
 local bob=custom and 0 or (mode==2 or mode==3) and -math.abs(cos(phase))*(mode==3 and 12 or 5) or sin(t*2)*1.4
 local hip=joint(0,-247+bob)
 local shoulderY=hip.y-145
 local farS=joint(-48,shoulderY+7)
 local nearS=joint(48,shoulderY)
 local farA,nearA=-.15-swing,.18+swing
 local farB,nearB=.12,-.10
 local hand="handNear"
 if mode==3 then farB=-.72;nearB=-.72
 elseif mode==4 then nearA=1.12;nearB=1.72+sin(t*8)*.27;hand="wave"
 elseif mode==5 then nearA=1.30;nearB=.28;hand="point" end
 if custom then farA,farB,nearA,nearB=custom[1],custom[2],custom[3],custom[4] end
 local farE=link(farS,75,farA)
 local nearE=link(nearS,75,nearA)
 local farW=link(farE,71,farA+farB)
 local nearW=link(nearE,71,nearA+nearB)
 local farH=joint(-26,hip.y+46)
 local nearH=joint(26,hip.y+46)
 local fa,na=swing,-swing
 local fb,nb=-math.max(0,sin(phase))*stride*.8,-math.max(0,-sin(phase))*stride*.8
 if custom then fa,fb,na,nb=custom[5],custom[6],custom[7],custom[8] end
 local farK=link(farH,95,fa)
 local nearK=link(nearH,95,na)
 local farF=link(farK,91,fa+fb)
 local nearF=link(nearK,91,na+nb)
 return {hip=hip,head=joint(4,shoulderY-29),farS=farS,nearS=nearS,farE=farE,nearE=nearE,
 farW=farW,nearW=nearW,farH=farH,nearH=nearH,farK=farK,nearK=nearK,farF=farF,nearF=nearF,hand=hand}
end
return P
