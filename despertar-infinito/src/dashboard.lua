-- Shared layout for rendering and mouse hit tests.
local M={}
M.actions={
 {key="1",label="Despertar",id="awaken"},{key="2",label="Treinar",id="train"},
 {key="3",label="Trabalhar",id="work"},{key="4",label="Explorar portal",id="raid"},
 {key="5",label="Avaliar rank",id="evaluate"},{key="6",label="Aprender habilidade",id="learn"},
 {key="7",label="Avancar um mes",id="wait"},{key="8",label="Loja e oficina",id="shop"},
 {key="9",label="Guildas e equipes",id="guild"},{key="0",label="Profissao",id="career"},
 {key="F2",label="Cidades e bens",id="city"},{key="F3",label="Vida social",id="social"},
 {key="F4",label="Relacionamentos",id="romance"},{key="F5",label="Familia",id="family"},
 {key="F7",label="Diario de vida",id="journal"},{key="F8",label="Contratos",id="contracts"},{key="F10",label="Ranking mundial",id="ranking"}
}
function M.layout(w)
 local left=250
 local right=300
 local center=w-left-right-64
 local x=left+32
 local regions={left={x=16,y=155,w=left,h=490},center={x=x,y=155,w=center,h=490},right={x=x+center+16,y=155,w=right,h=490},buttons={}}
 for i,a in ipairs(M.actions) do regions.buttons[i]={x=26,y=185+(i-1)*26,w=left-20,h=24,action=a} end
 regions.previous={x=regions.right.x+12,y=386,w=125,h=32}
 regions.next={x=regions.right.x+right-137,y=386,w=125,h=32}
 return regions
end
function M.inside(r,x,y) return x>=r.x and y>=r.y and x<r.x+r.w and y<r.y+r.h end
return M
