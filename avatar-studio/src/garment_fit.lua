-- Rest-pose garment proportions. Initial estimates from the sprite preview.
local F={}
local tops={1,1,1,1,1,1,.68,1}
local bottoms={.32,.53,1,1,.52,.48}
function F.resolve(kind,index,slot,bodyHeight)
 local q={slot[1],slot[2],slot[3],slot[4]}
 if kind=="top" and tops[index] then
  local full=slot.torso or bodyHeight*.24
  q[4]=full*tops[index]
  q[2]=slot[2]-full*.5+q[4]*.5
 elseif kind=="bottom" and bottoms[index] then
  q[4]=(slot.leg or bodyHeight*.46)*bottoms[index]
 elseif kind=="shoes" then
  q[2]=slot[2]-bodyHeight*.012
  q[3]=slot[3]*1.06
 end
 return q
end
return F
