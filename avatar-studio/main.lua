local C=require("src.catalog")
local Avatar=require("src.avatar")
local Life=require("src.life")
local Profiles=require("src.profiles")
local Portrait=require("src.portrait")
local Gallery=require("src.gallery")
local Cache=require("src.avatar_cache")
local gallery,cache,thumbs
local galleryOpen=false
local gallerySource="generated"
local styleMode=false
local profileCursor=0
local Expressions=require("src.expressions")
local expressionIndex=1
local lifeMode=false
local person,parents
local Rig=require("src.rig")
local Pose=require("src.pose")
local Timeline=require("src.timeline")
local joint=1
local avatar,rig
local function showPerson(p)
    person=p;avatar:applyAppearance(Life.appearance(p,Expressions.names[expressionIndex]))
end
local function newSeed() return love.math.random(1,2147483646) end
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
    avatar=Avatar.new();rig=Rig.new(avatar);cache=Cache.new(avatar,64);mount()
    local ok,err=avatar:loadFits();if not ok then setStatus(false,err) end
end
function love.update(dt) if rigMode and not galleryOpen then rig:update(dt) end end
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
local function saveProfile()
    local ok,err=Profiles.save(person)
    setStatus(ok,ok and ("Perfil salvo: "..person.seed) or err)
end
local function nextProfile()
    local ids=Profiles.list()
    if #ids==0 then status="Nenhum perfil salvo.";return end
    profileCursor=profileCursor%#ids+1
    local p,err=Profiles.load(ids[profileCursor])
    if p then expressionIndex=1;showPerson(p) end
    setStatus(p~=nil,p and ("Perfil "..profileCursor.." de "..#ids.." carregado.") or err)
end
local function exportPortrait()
    local ok,err=Portrait.export(avatar,"portrait.png",512)
    setStatus(ok,ok and ("Retrato salvo em "..love.filesystem.getSaveDirectory()) or err)
end
local function resetThumbs() thumbs={} end
local function openGallery(source)
    local people={}
    gallerySource=source or "generated"
    if gallerySource=="saved" then
        for _,id in ipairs(Profiles.list()) do
            local p=Profiles.load(id)
            if p then people[#people+1]=p end
        end
    else
        people=Life.population(newSeed(),48)
        local ages={0,1,7,11,15,17,25,35,45,55,70,80}
        for i,p in ipairs(people) do Life.setAge(p,ages[(i-1)%#ages+1]) end
    end
    gallery=Gallery.new(people,Life.stage,8)
    resetThumbs();galleryOpen=true
end
local function drawGallery(w,h)
    button(20,54,128,34,"Voltar",function() galleryOpen=false end)
    button(156,54,144,34,"Nova populacao",function() openGallery("generated") end)
    button(308,54,144,34,"Perfis salvos",function() openGallery("saved") end,gallerySource=="saved")
    local labels={"Todas","Bebes","Criancas","Adolescentes","Adultos","Idosos"}
    button(460,54,180,34,"Filtro: "..labels[gallery.filter],function() gallery:cycle();resetThumbs() end)
    button(w-200,54,84,34,"Anterior",function() gallery:move(-1);resetThumbs() end)
    button(w-108,54,88,34,"Proxima",function() gallery:move(1);resetThumbs() end)
    love.graphics.setColor(.15,.20,.30)
    love.graphics.print(string.format("%d personagens | Pagina %d de %d",#gallery:filtered(),gallery.page,gallery:pages()),20,100)
    local visible=gallery:visible()
    -- Prepare at most one uncached thumbnail per draw to avoid a long first frame.
    if avatar.mounted then
        for i,p in ipairs(visible) do
            if not thumbs[i] then
                local canvas,err=cache:get(p,"neutral")
                thumbs[i]={canvas=canvas,error=err}
                break
            end
        end
    end
    local cw=(w-64)/4
    local ch=(h-182)/2
    for i,p in ipairs(visible) do
        local x=20+((i-1)%4)*(cw+8)
        local y=126+math.floor((i-1)/4)*(ch+8)
        love.graphics.setColor(1,1,1)
        love.graphics.rectangle("fill",x,y,cw,ch,8,8)
        local thumb=thumbs[i]
        if thumb and thumb.canvas then
            local s=math.min((cw-16)/256,(ch-64)/384)
            love.graphics.push("all")
            love.graphics.setShader()
            love.graphics.setBlendMode("alpha","premultiplied")
            love.graphics.setColor(1,1,1,1)
            love.graphics.draw(thumb.canvas,x+(cw-256*s)/2,y+4,0,s,s)
            love.graphics.pop()
        else
            love.graphics.setColor(.35,.4,.48)
            love.graphics.printf(not avatar.mounted and "Importe Downloads.zip" or (thumb and "Sprite indisponivel" or "Preparando..."),x+8,y+ch/2-12,cw-16,"center")
        end
        love.graphics.setColor(.15,.20,.30)
        love.graphics.printf((p.model=="female" and "Feminino" or "Masculino").." | "..p.age.." anos",x,y+ch-54,cw,"center")
        button(x+8,y+ch-32,cw-16,26,"Editar #"..p.seed,function()
            galleryOpen=false;rigMode=false;lifeMode=true;styleMode=false;expressionIndex=1
            if not parents then parents={Life.new(newSeed(),{model="female",age=30}),Life.new(newSeed(),{model="male",age=30})} end
            showPerson(Life.snapshot(p))
        end)
    end
    if #visible==0 then love.graphics.printf("Nenhum personagem encontrado.",20,h/2,w-40,"center") end
end
function love.draw()
    local w,h=love.graphics.getDimensions()
    buttons={}
    love.graphics.setColor(0.12,0.17,0.25)
    love.graphics.print("AVATAR STUDIO  |  ALPHA 0.10",24,20)
    love.graphics.print(status,24,h-28)
    if galleryOpen then drawGallery(w,h);return end
    button(w-164,12,144,32,"Galeria de avatares",function() openGallery(gallerySource) end)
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
    button(20,485,180,38,rigMode and "Modo: animacao" or "Modo: avatar",function() rigMode=not rigMode;lifeMode=false;status=rigMode and "Rig masculino; roupas por malha experimental." or "Modo avatar estatico." end,rigMode)
    if not rigMode then
        button(20,530,180,38,lifeMode and "Voltar a pecas" or "Gerador de vida",function()
            lifeMode=not lifeMode;styleMode=false
            if lifeMode then
                if not parents then parents={Life.new(newSeed(),{model="female",age=30}),Life.new(newSeed(),{model="male",age=30})} end
                showPerson(person or Life.snapshot(parents[1]))
            end
        end,lifeMode)
    end
    if rigMode then
        button(20,656,180,32,rig.clothes and "Malha: ligada" or "Malha: desligada",function() rig.clothes=not rig.clothes end,rig.clothes)
        button(20,530,180,38,rig.custom and "Pose manual" or Pose.names[rig.mode],function() if rig.custom then rig:setCustom(false) else rig:step() end end)
        button(20,575,86,38,rig.playing and "Pausar" or "Tocar",function() rig.playing=not rig.playing end)
        button(114,575,86,38,"Ossos",function() rig.debug=not rig.debug end,rig.debug)
        button(20,620,180,32,rig.custom and "Voltar a pecas" or "Editor de poses",function() rig:setCustom(not rig.custom) end,rig.custom)
    end
    for i,k in ipairs(C.order) do
        button(20,65+(i-1)*45,180,38,C.labels[k],function() focus=i;lifeMode=false end,focus==i)
    end
    if lifeMode and person then
        button(20,575,180,38,styleMode and "Voltar a familia" or "Personalizar",function() styleMode=not styleMode end,styleMode)
        button(20,620,180,32,"Salvar perfil",saveProfile)
        button(20,656,180,32,"Carregar proximo",nextProfile)
        if styleMode then
            local stage=Life.stage(person.age)
            love.graphics.setColor(.15,.20,.30)
            love.graphics.print("PERSONALIZAR PERSONAGEM",right,70)
            local function stepHair(delta)
                showPerson(Life.setHair(person,(person.style.hair+delta)%(#C.parts.hair+1)))
            end
            love.graphics.print("Penteado: "..person.style.hair,right,104)
            button(right,130,150,34,"Anterior",function() stepHair(-1) end)
            button(right+158,130,150,34,"Seguinte",function() stepHair(1) end)
            love.graphics.setColor(.15,.20,.30)
            love.graphics.print("Tintura: "..(person.style.dye==0 and "Natural" or person.style.dye),right,180)
            for i=0,5 do
                button(right+i*51,204,47,34,tostring(i),function() showPerson(Life.setDye(person,i)) end,person.style.dye==i)
            end
            local wearable=stage=="teen" or stage=="adult" or stage=="senior"
            if wearable then
                for i,k in ipairs({"top","bottom","shoes","accessory"}) do
                    local y=256+(i-1)*65
                    local item=avatar:part(k)
                    love.graphics.setColor(.15,.20,.30)
                    love.graphics.print(C.labels[k]..": "..(item and item.label or "Nenhum"),right,y)
                    local function stepOutfit(delta)
                        local outfit={}
                        for _,slot in ipairs({"top","bottom","shoes","accessory"}) do outfit[slot]=avatar.selected[slot] or 0 end
                        outfit[k]=(outfit[k]+delta)%(#C.parts[k]+1)
                        showPerson(Life.setOutfit(person,stage,outfit))
                    end
                    button(right,y+23,150,30,"Anterior",function() stepOutfit(-1) end)
                    button(right+158,y+23,150,30,"Seguinte",function() stepOutfit(1) end)
                end
            else
                love.graphics.setColor(.15,.20,.30)
                love.graphics.printf("Roupas infantis ajustadas ainda nao disponiveis.",right,258,308)
            end
            if person.model=="female" and stage=="adult" then
                button(right,525,308,34,person.style.pregnant and "Gestacao: sim" or "Gestacao: nao",function() showPerson(Life.setPregnant(person,not person.style.pregnant)) end)
            end
            button(right,571,308,32,"Exportar retrato 512x512",exportPortrait)
            button(right,610,308,38,"Exportar corpo inteiro",export)
            return
        end
        love.graphics.setColor(.15,.20,.30)
        love.graphics.print("GERADOR DE VIDA",right,70)
        love.graphics.print("Idade: "..person.age.." | "..Life.stage(person.age),right,100)
        love.graphics.print("Modelo: "..person.model.." | Seed: "..person.seed,right,125)
        button(right,158,150,38,"Nova mulher",function() showPerson(Life.new(newSeed(),{model="female"})) end)
        button(right+158,158,150,38,"Novo homem",function() showPerson(Life.new(newSeed(),{model="male"})) end)
        button(right,208,150,38,"-1 ano",function() showPerson(Life.setAge(person,math.max(0,person.age-1))) end)
        button(right+158,208,150,38,"+1 ano",function() showPerson(Life.setAge(person,math.min(120,person.age+1))) end)
        for i,age in ipairs({0,7,15,25,70}) do
            button(right+(i-1)*62,258,58,34,tostring(age),function() showPerson(Life.setAge(person,age)) end,person.age==age)
        end
        button(right,307,150,38,"- Biotipo",function() showPerson(Life.setWeight(person,math.max(-1,person.style.weight-1))) end)
        button(right+158,307,150,38,"+ Biotipo",function() showPerson(Life.setWeight(person,math.min(1,person.style.weight+1))) end)
        love.graphics.setColor(.15,.20,.30);love.graphics.print("Familia de teste",right,364)
        button(right,391,150,38,"Ver progenitor A",function() showPerson(Life.snapshot(parents[1])) end)
        button(right+158,391,150,38,"Ver progenitor B",function() showPerson(Life.snapshot(parents[2])) end)
        button(right,438,150,38,"Usar como A",function() parents[1]=Life.snapshot(person);status="Progenitor A definido." end)
        button(right+158,438,150,38,"Usar como B",function() parents[2]=Life.snapshot(person);status="Progenitor B definido." end)
        button(right,486,308,38,"Gerar filho / filha",function() showPerson(Life.child(parents[1],parents[2],newSeed())) end)
        love.graphics.setColor(.15,.20,.30)
        love.graphics.printf("Pele "..person.genes.skin.." | Cabelo "..person.genes.hair.." | Olhos "..person.genes.eyes.."\nNariz "..person.genes.nose.." | Boca "..person.genes.mouth,right,539,308)
        button(right,571,308,32,"Expressao: "..Expressions.labels[expressionIndex],function()
            expressionIndex=expressionIndex%#Expressions.names+1
            showPerson(person)
        end)
        button(right,610,308,38,"Exportar PNG",export)
        return
    end
    if rigMode and rig.custom then
        local tl=rig.timeline
        love.graphics.setColor(.15,.20,.30)
        love.graphics.print("Linha do tempo | 30 FPS | 2 s",right,70)
        local tx,ty,tw=right+10,112,288
        love.graphics.setColor(.80,.83,.88);love.graphics.rectangle("fill",tx,ty,tw,28,4,4)
        for f in pairs(tl.keys) do
            love.graphics.setColor(.18,.40,.66);love.graphics.rectangle("fill",tx+tw*f/Timeline.last-2,ty,4,28)
        end
        love.graphics.setColor(.9,.35,.22);love.graphics.rectangle("fill",tx+tw*tl.frame/Timeline.last-2,ty-4,4,36)
        buttons[#buttons+1]={x=tx,y=ty-5,w=tw,h=38,fn=function(x) rig:seek((x-tx)/tw*Timeline.last) end}
        love.graphics.setColor(.15,.20,.30);love.graphics.print(string.format("Quadro %02d / %02d",tl.frame,Timeline.last),right,155)
        button(right,182,150,32,"-1 quadro",function() rig:seek(tl.frame-1) end)
        button(right+158,182,150,32,"+1 quadro",function() rig:seek(tl.frame+1) end)
        button(right,222,150,32,"Criar chave",function() rig:seek(tl.frame);tl:add() end)
        button(right+158,222,150,32,"Excluir chave",function() rig:seek(tl.frame);if not tl:remove() then status="Quadro zero protegido." end end)
        for i,label in ipairs(Timeline.labels) do
            local yy=266+(i-1)*27
            button(right,yy,192,24,label,function() joint=i end,joint==i)
            love.graphics.setColor(.15,.20,.30)
            love.graphics.printf(string.format("%.0f graus",math.deg(tl:sample(tl.frame)[i])),right+194,yy+5,114,"right")
        end
        button(right,489,150,34,"-5 graus",function() rig:seek(tl.frame);tl:change(joint,-math.rad(5)) end)
        button(right+158,489,150,34,"+5 graus",function() rig:seek(tl.frame);tl:change(joint,math.rad(5)) end)
        button(right,531,150,32,"Salvar animacao",function() local ok,err=love.filesystem.write("animation.avt",tl:encode());setStatus(ok,ok and "Animacao salva." or err) end)
        button(right+158,531,150,32,"Carregar animacao",function() local data=love.filesystem.read("animation.avt");local t,err=Timeline.decode(data);if t then rig.timeline=t;rig:seek(0) end;setStatus(t~=nil,t and "Animacao carregada." or err) end)
        button(right,571,150,32,rig.blink and "Piscar: sim" or "Piscar: nao",function() rig.blink=not rig.blink end,rig.blink)
        button(right+158,571,150,32,rig.talk and "Fala: sim" or "Fala: nao",function() rig.talk=not rig.talk end,rig.talk)
        button(right,610,308,38,"Exportar quadro PNG",export)
        return
    end
    local k=C.order[focus];local p=avatar:part(k);local a=avatar:offset(k)
    if rigMode and (k=="top" or k=="bottom") then
        love.graphics.setColor(.15,.20,.30);love.graphics.print("Ajuste experimental da malha",right,675)
    end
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
    if not rigMode and k~="body" and p then
        button(right,656,150,32,"Gravar encaixe",function()
            local ok,err=avatar:saveFit(k);setStatus(ok,ok and "Encaixe compartilhado salvo." or err)
        end)
        button(right+158,656,150,32,"Apagar encaixe",function()
            local ok,err=avatar:resetFit(k);setStatus(ok,ok and "Encaixe original restaurado." or err)
        end)
    end
end
function love.mousepressed(x,y,b)
    if b~=1 then return end
    for _,v in ipairs(buttons) do if x>=v.x and x<=v.x+v.w and y>=v.y and y<=v.y+v.h then v.fn(x,y);return end end
end
function love.keypressed(key)
    if galleryOpen then
        if key=="escape" then galleryOpen=false elseif key=="left" then gallery:move(-1);resetThumbs() elseif key=="right" then gallery:move(1);resetThumbs() end
        return
    end
    if rigMode and rig.custom then
        if key=="space" then rig.playing=not rig.playing
        elseif key=="left" then rig:seek(rig.timeline.frame-1)
        elseif key=="right" then rig:seek(rig.timeline.frame+1)
        elseif key=="up" or key=="down" then rig:seek(rig.timeline.frame);rig.timeline:change(joint,math.rad(key=="up" and 5 or -5)) end
        return
    end
    local k=C.order[focus];local a=avatar:offset(k)
    if key=="left" then a.x=a.x-2 elseif key=="right" then a.x=a.x+2
    elseif key=="up" then a.y=a.y-2 elseif key=="down" then a.y=a.y+2
    elseif key=="tab" then focus=focus%#C.order+1 end
end
