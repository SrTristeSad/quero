local A={}
local skins={{.80,.60,.44},{.58,.37,.25},{.91,.73,.57},{.38,.23,.17},{.69,.47,.32}}
local hairs={{.13,.10,.08},{.25,.16,.10},{.55,.39,.20},{.44,.20,.12},{.63,.64,.60}}
local clothes={{.27,.39,.33},{.33,.39,.48},{.47,.33,.25},{.41,.42,.24},{.35,.30,.39}}
function A.seed(key)
    local n=17
    for i=1,#key do n=(n*131+key:byte(i))%2147483647 end
    return n
end
local function random(seed)
    return function(limit) seed=(seed*48271)%2147483647; return seed%limit+1 end
end
function A.features(key)
    local r=random(A.seed(key))
    return {skin=r(#skins),hair=r(#hairs),clothes=r(#clothes),style=r(4),face=r(3),accessory=r(4)}
end
function A.portrait(g,key,x,y,size,age,dead)
    local f=A.features(key)
    g.push('all'); g.translate(x,y); g.scale(size/100,size/100)
    local function color(c) g.setColor(c[1],c[2],c[3],1) end
    local function rect(c,x,y,w,h) color(c); g.rectangle('fill',x,y,w,h) end
    local function oval(c,x,y,rx,ry) color(c); g.ellipse('fill',x,y,rx,ry) end
    local skin,hair,shirt=skins[f.skin],hairs[f.hair],clothes[f.clothes]
    if age and age>=65 then hair={.61,.62,.60} end
    rect({.12,.17,.18},0,0,100,100)
    rect({.18,.24,.24},6,6,88,88)
    color(shirt); g.polygon('fill',10,100,15,86,34,76,66,76,85,86,90,100)
    rect(skin,43,66,14,17)
    if f.style==3 then oval(hair,50,44,27,32) end
    local width=f.face==1 and 20 or f.face==2 and 23 or 25
    oval(skin,50,45,width,29)
    oval(hair,50,25,width+2,13)
    if f.style==1 then rect(hair,29,25,8,26)
    elseif f.style==2 then rect(hair,64,24,8,30)
    elseif f.style==3 then rect(hair,25,36,8,39); rect(hair,67,36,8,39)
    else rect(hair,26,25,48,8) end
    local ink={.10,.11,.10}
    rect(ink,39,43,5,3); rect(ink,56,43,5,3)
    rect({skin[1]*.75,skin[2]*.75,skin[3]*.75},49,48,3,7)
    rect(ink,44,61,12,2)
    if f.accessory==1 then
        color(ink); g.setLineWidth(2)
        g.rectangle('line',35,39,15,12); g.rectangle('line',51,39,15,12); g.line(50,44,51,44)
    elseif f.accessory==2 and (age or 18)>=18 then rect({.59,.64,.60},44,77,12,4) end
    if dead then g.setColor(.05,.07,.08,.55); g.rectangle('fill',0,0,100,100) end
    g.setColor(.35,.45,.43,1); g.setLineWidth(1); g.rectangle('line',.5,.5,99,99)
    g.pop()
end
function A.scene(g,kind,x,y,w,h,hour,rain)
    g.push('all'); g.translate(x,y); g.scale(w/240,h/100)
    local night=hour and (hour<6 or hour>=20)
    local function fill(c,x,y,w,h) g.setColor(c[1],c[2],c[3],1); g.rectangle('fill',x,y,w,h) end
    local sky=night and {.075,.10,.16} or {.24,.32,.33}
    fill(sky,0,0,240,100)
    g.setColor(night and {.68,.72,.76,1} or {.80,.70,.44,1}); g.circle('fill',192,23,10)
    local r=random(A.seed(kind))
    for i=1,9 do
        local bx=(i-1)*28; local bh=14+r(26)
        fill({.17,.22,.23},bx,64-bh,23,bh)
        if i%2==0 then fill({.11,.16,.17},bx+5,65-bh,5,7) end
    end
    fill({.13,.20,.18},0,64,240,36)
    if kind=='shelter' then
        fill({.40,.38,.29},58,44,86,43)
        g.setColor(.25,.26,.22,1); g.polygon('fill',50,44,102,22,152,44)
        fill({.12,.16,.15},91,60,19,27); fill({.77,.64,.32},67,54,15,10)
        for i=0,5 do fill({.28,.33,.22},166+i*11,72,6,20) end
    elseif kind=='people' then
        for i=1,3 do
            local bx=52+i*37
            g.setColor(.14,.20,.21,1); g.circle('fill',bx,48,8)
            fill({.14,.20,.21},bx-8,57,16,27)
        end
        fill({.72,.41,.19},112,79,15,6)
    else
        for i=0,4 do
            local bx=15+i*46; local bh=23+r(30)
            fill({.12,.17,.17},bx,78-bh,33,bh)
            for j=0,2 do fill({.28,.33,.30},bx+5+j*9,83-bh,4,7) end
        end
        g.setColor(.55,.54,.42,1); g.line(20,99,98,76,143,76,215,99)
    end
    if rain and rain>0 then
        g.setColor(.65,.77,.82,.25)
        for i=0,18 do local rx=(i*29)%235; local ry=(i*17)%75; g.line(rx,ry,rx+4,ry+10) end
    end
    g.pop()
end
return A
