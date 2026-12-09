-- Coordinates measured on the original 2688 x 1512 sheets.
-- Each entry: face bounds, shoulders (L/R/y), waist (L/R/y), hand (x/y).
-- Face bounds include the visible head and ear. Clothing is still a flat overlay.
local data={
 {200,198,372,420,145,410,457,145,413,744,467,884},
 {616,309,792,526,600,806,570,609,802,830,840,946},
 {1020,182,1188,397,980,1222,441,1000,1222,726,1260,896},
 {1445,122,1606,343,1374,1642,389,1430,1620,707,1660,884},
 {1887,150,2065,380,1790,2130,420,1840,2120,767,2176,898},
 {2350,149,2524,369,2300,2560,414,2320,2530,742,2595,890},
 {79,1061,196,1202,72,210,1210,83,218,1302,228,1302},
 {426,1106,543,1247,374,505,1238,330,450,1290,539,1355},
 {628,562,765,732,612,776,760,628,778,1000,792,1050},
 {894,565,1025,734,880,1040,760,898,1025,985,1065,1050},
 {1176,292,1304,471,1120,1336,505,1154,1330,815,1362,942},
 {1470,315,1603,489,1430,1622,520,1454,1615,790,1650,944},
 {1775,261,1900,435,1730,1922,475,1736,1944,782,1963,916},
 {2118,260,2257,450,2045,2290,470,2070,2290,810,2301,930},
 {2440,303,2575,486,2384,2604,518,2392,2590,815,2622,939}
}
local M={}
function M.slots(index,body,x,y,w,h)
 local d=assert(data[index],"Missing body landmarks")
 local sx,sy=w/body.w,h/body.h
 local function px(v) return x+(v-body.x)*sx end
 local function py(v) return y+(v-body.y)*sy end
 local headW=(d[3]-d[1])*sx
 local headH=(d[4]-d[2])*sy
 local hx=px(d[1]+(d[3]-d[1])*0.60)
 local hy=py(d[2])
 local waistX=px((d[8]+d[9])/2)
 local shoulderX=px((d[5]+d[6])/2)
 local sw=(d[6]-d[5])*sx
 local ww=(d[9]-d[8])*sx
 local waistY=py(d[10])
 local shoulderY=py(d[7])
 local foot=y+h
 return {
 portrait={px((d[1]+d[3])/2),hy+headH*.58,headW,headH},
 eyes={hx,hy+headH*.49,headW*.73},
 nose={hx+headW*.10,hy+headH*.66,headW*.23},
 mouth={hx+headW*.06,hy+headH*.82,headW*.45},
 hair={px((d[1]+d[3])/2),hy+headH*.10,headW*1.18},
 top={shoulderX,shoulderY+(waistY-shoulderY)*.5,sw*1.12,torso=waistY-shoulderY},
 bottom={waistX,waistY,ww*1.05,leg=foot-waistY},
 shoes={x+w*.53,foot-h*.032,w*.74},
 ear={px(d[1]+(d[3]-d[1])*.09),hy+headH*.65,headW*.23},
 neck={shoulderX,shoulderY+headH*.09,headW*.9},
 wrist={px(d[11]),py(d[12])-headH*.21,headW*.27},
 hand={px(d[11]),py(d[12]),headW*.65},
 crown={px((d[1]+d[3])/2),hy,headW*1.22},
 chin={hx,hy+headH*.90,headW*.72},
 back={shoulderX,shoulderY+headH*.7,sw*.9}
 }
end
return M
