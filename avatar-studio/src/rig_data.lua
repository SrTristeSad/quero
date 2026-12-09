-- Bounding boxes from connected alpha components of the supplied rig sheet.
-- Points use absolute sheet pixels, not coordinates relative to a trimmed sprite.
local D={}
local function part(id,b,root,tip)
 D[id]={id="rig_"..id,sheet="rig",rect={b[1]-4,b[2]-4,b[3]-b[1]+8,b[4]-b[2]+8},root=root,tip=tip}
end
part("head",{214,106,445,452},{323,425})
part("neck",{610,222,818,399},{710,250})
part("torso",{1043,76,1398,589},{1230,550})
part("hips",{1682,198,2017,492},{1850,230})
part("upperFar",{219,607,396,925},{332,674},{260,882})
part("upperNear",{586,607,756,919},{640,674},{714,879})
part("lowerFar",{999,654,1113,951},{1070,695},{1038,927})
part("lowerNear",{1318,654,1464,938},{1360,695},{1429,914})
part("handFar",{1659,695,1798,954},{1705,715},{1744,913})
part("handNear",{1951,687,2065,945},{1994,709},{2008,906})
part("thighFar",{230,1015,420,1436},{340,1090},{286,1397})
part("thighNear",{571,1013,757,1436},{657,1090},{711,1395})
part("shinFar",{1006,1024,1157,1436},{1092,1090},{1062,1405})
part("shinNear",{1314,1019,1455,1419},{1390,1085},{1390,1388})
part("footFar",{1648,1197,1828,1446},{1702,1220})
part("footNear",{1904,1180,2142,1404},{1970,1204})
part("open",{2294,114,2520,364},{2322,337},{2403,228})
part("fist",{2302,430,2479,616},{2334,590},{2410,485})
part("point",{2295,681,2537,860},{2320,828},{2469,720})
part("grip",{2306,917,2502,1102},{2340,1068},{2454,974})
part("wave",{2310,1158,2530,1409},{2340,1380},{2418,1260})
return D
