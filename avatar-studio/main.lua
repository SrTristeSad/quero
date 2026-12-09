local C=require("src.catalog")
local Avatar=require("src.avatar")
local Rig=require("src.rig")
local Pose=require("src.pose")
local avatar,rig
local rigMode=false
local focus=1
local buttons={}
local status=""
local previewH=520
local palette={{1,1,1},{0.85,0.71,0.60},{0.65,0.45,0.32},{0.34,0.23,0.18},{0.23,0.25,0.29},{0.48,0.67,0.88},{0.9,0.38,0.36},{0.74,0.65,0.9}}
local function setStatus(ok,msg) status=ok and msg or "Falha: "..tostring(msg) end
local function mount()
    local ok,err=avatar:mount("Downloads.zip")
    if not ok then ok,err=avatar:mount(love.filesystem.getSaveDirectory().."/Downloads.zip") end
    if ok then status="Pacote importado. Ajuste as pecas no painel." else status="Coloque Downloads.zip ao lado de main.lua e reinicie." end
end
function love.load()
    love.graphics.setBackgroundColor(0.94,0.95,0.97)
    avatar=Avatar.new();rig=Rig.new(avatar);mount()
end
function love.update(dt) if rigMode then rig:update(dt) end end
local function render(x,y,h) if rigMode then return rig:draw(x,y,h) end return avatar:draw(x,y,h) end
local function button(x,y,w,h,label,fn,selected)
    love.graphics.setColor(selected and 0.25 or 1,selected and 0.40 or 1,selected and 0.66 or 1)
    love.graphics.rectangle("fill",x,y,w,h,7,7)
    love.graphics.setColor(selected and 1 or 0.18,selected and 1 or 0.22,selected and 1 or 0.30)
    love.graphics.printf(label,x+4,y+(h-14)/2,w-8,"center")
    buttons[#buttons+1]={x=x,y=y,w=w,h=h,fn=fn}
end
local function export()
    if not avatar.mounted then status="Importe o pacote primeiro.";return end
    local canvas=love.graphics.newCanvas(1200,1400)
    love.graphics.push("all");love.graphics.setCanvas(canvas);love.graphics.clear(0,0,0,0)
    -- Preserve the calibrated preview scale and offsets.
    love.graphics.origin();love.graphics.scale(2,2)
    local debug=rig.debug;rig.debug=false
    local drawn=render(300,650,previewH);rig.debug=debug
    love.graphics.setCanvas();love.graphics.pop()
    if not drawn then status="Sprite indisponivel.";return end
    local ok,err=pcall(function() local image=canvas:newImageData();image:mapPixel(function(x,y,r,g,b,a) if a>0 then return math.min(1,r/a),math.min(1,g/a),math.min(1,b/a),a end return 0,0,0,0 end);image:encode("png","avatar.png") end)
    setStatus(ok,ok and "PNG salvo em "..love.filesystem.getSaveDirectory() or err)
end
function love.draw()
    local w,h=love.graphics.getDimensions()
    buttons={}
    love.graphics.setColor(0.12,0.17,0.25)
    love.graphics.print("AVATAR STUDIO  |  ALPHA 0.3",24,20)
    love.graphics.print(status,24,h-28)
    local panelW=310;local right=w-panelW-20
    love.graphics.setColor(0.88,0.90,0.94)
    love.graphics.rectangle("fill",220,60,right-240,h-116,10,10)
    local scale=math.min((h-160)/previewH,(right-260)/450)
    love.graphics.push("all")
    love.graphics.translate((220+right-20)/2,h-78)
    love.graphics.scale(scale,scale)
    local drawn=render(0,0,previewH)
    love.graphics.pop()
    if not drawn then
        love.graphics.setColor(0.2,0.25,0.35)
        love.graphics.printf("Pacote de sprites necessario",230,h/2,right-260,"center")
    end
    button(20,485,180,38,rigMode and "Modo: animacao" or "Modo: avatar",function() rigMode=not rigMode;status=rigMode and "Rig masculino de teste; roupas nao integradas." or "Modo avatar estatico." end,rigMode)
    if rigMode then
        button(20,530,180,38,Pose.names[rig.mode],function() rig:step() end)
        button(20,575,86,38,rig.playing and "Pausar" or "Tocar",function() rig.playing=not rig.playing end)
        button(114,575,86,38,"Ossos",function() rig.debug=not rig.debug end,rig.debug)
        button(20,620,180,32,"Reiniciar pose",function() rig.time=0 end)
    end
    for i,k in ipairs(C.order) do
        button(20,65+(i-1)*45,180,38,C.labels[k],function() focus=i end,focus==i)
    end
    local k=C.order[focus];local p=avatar:part(k);local a=avatar:offset(k)
    love.graphics.setColor(0.15,0.20,0.30)
    love.graphics.print(C.labels[k],right,70)
    button(right,102,46,38,"<",function() avatar:step(k,-1) end)
    button(right+52,102,204,38,p and p.label or "Nenhum",function() end)
    button(right+262,102,46,38,">",function() avatar:step(k,1) end)
    love.graphics.print(string.format("Peca %d de %d",avatar.selected[k] or 0,#C.parts[k]),right,151)
    local function change(label,y,value,minus,plus)
        love.graphics.setColor(0.15,0.20,0.30);love.graphics.print(label..": "..value,right,y)
        button(right+170,y-10,60,34,"-",minus);button(right+238,y-10,60,34,"+",plus)
    end
    change("Horizontal",202,a.x,function() a.x=a.x-2 end,function() a.x=a.x+2 end)
    change("Vertical",250,a.y,function() a.y=a.y-2 end,function() a.y=a.y+2 end)
    change("Escala",298,string.format("%.2f",a.scale),function() a.scale=math.max(.1,a.scale-.05) end,function() a.scale=math.min(5,a.scale+.05) end)
    button(right,333,308,38,"Restaurar encaixe",function() avatar.adjust[k]=nil end)
    love.graphics.setColor(0.15,0.20,0.30);love.graphics.print("Cor seletiva (experimental)",right,390)
    for i,c in ipairs(palette) do
        local bx=right+(i-1)%4*76;local by=418+math.floor((i-1)/4)*44
        button(bx,by,68,36,"",function() if k=="body" or k=="eyes" or k=="nose" or k=="mouth" then avatar.colors.body=c elseif k~="accessory" then avatar.colors[k]=c else status="Acessorios mantem a cor original nesta versao." end end)
        love.graphics.setColor(c);love.graphics.rectangle("fill",bx+6,by+6,56,24,4,4)
    end
    button(right,520,308,38,"Aleatorio",function() avatar:randomize() end)
    button(right,565,150,38,"Salvar",function() local ok,err=avatar:save();setStatus(ok,ok and "Personagem salvo." or err) end)
    button(right+158,565,150,38,"Carregar",function() local ok,err=avatar:load();setStatus(ok,ok and "Personagem carregado." or err) end)
    button(right,610,308,38,"Exportar PNG",export)
end
function love.mousepressed(x,y,b)
    if b~=1 then return end
    for _,v in ipairs(buttons) do if x>=v.x and x<=v.x+v.w and y>=v.y and y<=v.y+v.h then v.fn();return end end
end
function love.keypressed(key)
    local k=C.order[focus];local a=avatar:offset(k)
    if key=="left" then a.x=a.x-2 elseif key=="right" then a.x=a.x+2
    elseif key=="up" then a.y=a.y-2 elseif key=="down" then a.y=a.y+2
    elseif key=="tab" then focus=focus%#C.order+1 end
end
