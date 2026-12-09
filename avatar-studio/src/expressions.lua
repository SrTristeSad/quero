-- Mapping verified against the original Gemini facial sheet, row-major order.
local E={}
E.names={"neutral","happy","angry","sad","surprised","tired","closed"}
E.labels={"Neutro","Feliz","Bravo","Triste","Surpreso","Cansado","Olhos fechados"}
local adult={
 male={neutral={1,9,4},happy=1,angry=2,sad=7,surprised=5,tired=3,closed=6},
 female={neutral={17,22,25},happy=22,angry=18,sad=32,surprised=21,tired=19,closed=30},
 child={neutral={33,34,40},happy=34,angry=38,sad=39,surprised=37,tired=39,closed=36}
}
local mouth={happy=3,angry=17,sad=5,surprised=7,tired=11,closed=1}
function E.resolve(p,stage,name)
 name=name or "neutral"
 local group=adult[(stage=="baby" or stage=="child") and "child" or p.model]
 local entry=assert(group[name],"unknown expression")
 local eye=type(entry)=="table" and entry[(p.genes.eyes-1)%#entry+1] or entry
 local neutralMouths={1,2,11,6}
 return eye,name=="neutral" and neutralMouths[(p.genes.mouth-1)%4+1] or mouth[name]
end
return E
