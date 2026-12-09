-- Production sheets supplied by the author, 2688 x 1512.
local C = {}
local prefix = "Gemini_Generated_Image_"
local function filename(s) return prefix .. s .. ".png" end
C.sheets = {
    adult = filename("b4vuf3b4vuf3b4vu"),
    age = filename("2dldy02dldy02dld"),
    face = filename("kilgg6kilgg6kilg"),
    hair = filename("q5c2yfq5c2yfq5c2"),
    top = filename("dyxts4dyxts4dyxt (1)"),
    lower = filename("dyxts4dyxts4dyxt"),
    accessory = filename("k696aqk696aqk696"),
    rig = filename("s4oqrls4oqrls4oq")
}
C.order = {"body","eyes","nose","mouth","hair","top","bottom","shoes","accessory"}
C.labels = {body="Corpo",eyes="Olhos",nose="Nariz",mouth="Boca",hair="Cabelo",top="Roupa superior",bottom="Roupa inferior",shoes="Calcados",accessory="Acessorio"}
C.parts = {}
for _, k in ipairs(C.order) do C.parts[k] = {} end
local function add(category,sheet,label,x1,y1,x2,y2,extra)
    local list = C.parts[category]
    local p = {id=category.."_"..(#list+1),sheet=sheet,label=label,rect={x1,y1,x2-x1,y2-y1}}
    for k,v in pairs(extra or {}) do p[k]=v end
    list[#list+1]=p
end
local function row(category,sheet,labels,xs,y1,y2,extras)
    for i,label in ipairs(labels) do add(category,sheet,label,xs[i],y1,xs[i+1],y2,extras and extras[i]) end
end
row("body","adult",{"Curvilinea","Compacta","Atletica","Esguio","Robusto","Relaxado"},
    {0,520,900,1315,1710,2220,2688},0,1512,
    {{stage="adult"},{stage="adult"},{stage="adult"},{stage="adult"},{stage="adult"},{stage="adult"}})
row("body","age",{"Bebe sentado","Bebe engatinhando","Crianca A","Crianca B","Adolescente A","Adolescente B","Gestante","Idoso","Idosa"},
    {0,270,570,827,1083,1389,1680,1995,2328,2688},0,1512,
    {{stage="baby"},{stage="baby"},{stage="child"},{stage="child"},{stage="teen"},{stage="teen"},{stage="adult"},{stage="senior"},{stage="senior"}})
for j=1,5 do
    local ys={0,207,400,583,750,950}
    local names={}
    for i=1,8 do names[i]="Olhos "..((j-1)*8+i) end
    row("eyes","face",names,{0,365,695,1025,1350,1675,2000,2330,2688},ys[j],ys[j+1])
end
row("nose","face",{"Nariz 1","Nariz 2","Nariz 3","Nariz 4","Nariz 5","Nariz 6","Nariz 7","Nariz 8","Nariz 9","Nariz 10"},
    {0,300,560,820,1080,1340,1600,1860,2120,2370,2688},1050,1220)
for j=1,2 do
    local names={}
    for i=1,10 do names[i]="Boca "..((j-1)*10+i) end
    row("mouth","face",names,{0,300,560,820,1080,1340,1600,1860,2120,2370,2688},j==1 and 1220 or 1360,j==1 and 1360 or 1512)
end
for j=1,4 do
    local names={}
    for i=1,4 do names[i]="Cabelo "..((j-1)*4+i) end
    local ys={0,411,775,1125,1512}
    row("hair","hair",names,{0,690,1350,2010,2688},ys[j],ys[j+1])
end
row("top","top",{"Regata","Camiseta","Camisa","Estampada"},{0,670,1350,2010,2688},0,750)
row("top","top",{"Moletom","Jaqueta","Cropped","Polo"},{0,670,1350,2010,2688},750,1512)
row("bottom","lower",{"Short","Cargo","Jeans","Moletom","Bermuda","Saia"},{0,485,915,1330,1760,2190,2688},0,1120)
row("shoes","lower",{"Chinelo","Sandalia","Tenis","Cano alto","Sapato","Pantufa"},{0,485,920,1350,1780,2230,2688},1120,1512)
local acc={{"Brincos","Colar","Pulseiras","Relogio","Oculos","Oculos escuros"},{"Bone","Chapeu","Touca","Fone","Barba","Bigode"},{"Mochila","Bolsa","Celular","Controle","Cafe","Chaves"},{"Livro","Bengala","Chupeta","Mamadeira","Chocalho","Urso"}}
local ys={0,400,755,1120,1512}
for j=1,4 do row("accessory","accessory",acc[j],{0,485,935,1340,1760,2200,2688},ys[j],ys[j+1]) end
-- Correct explicit accessory labels against the actual sheet.
C.parts.accessory[3].label="Pulseiras"
C.parts.accessory[4].label="Relogio"
local slots={"ear","neck","wrist","wrist","eyes","eyes","crown","crown","crown","crown","chin","mouth","back","hand","hand","hand","hand","hand","hand","hand","mouth","hand","hand","hand"}
for i,p in ipairs(C.parts.accessory) do p.anchor=slots[i] end
require("src.bounds").apply(C.parts)
return C
