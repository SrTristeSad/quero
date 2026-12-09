local M={}
M.materials={{name="Cristal",price=22},{name="Essencia",price=25},{name="Fragmento",price=30},{name="Nucleo",price=35}}
M.catalog={
 {id="blade",name="Lamina de treinamento",slot="weapon",rarity="Comum",price=120,attack=4},
 {id="vest",name="Colete reforcado",slot="armor",rarity="Comum",price=140,defense=2,hp=12},
 {id="crystal",name="Espada cristalina",slot="weapon",rarity="Rara",fee=60,recipe={Cristal=3},attack=9},
 {id="cloak",name="Manto espectral",slot="armor",rarity="Rara",fee=70,recipe={Essencia=3},defense=4,mana=8},
 {id="relic",name="Lamina de reliquia",slot="weapon",rarity="Epica",fee=160,recipe={Fragmento=4,Nucleo=2},attack=17},
 {id="plate",name="Armadura arcana",slot="armor",rarity="Epica",fee=180,recipe={Nucleo=4,Cristal=2},defense=7,hp=30,mana=10}
}
function M.item(id)
 for _,item in ipairs(M.catalog) do if item.id==id then return item end end
end
local function own(p,id) return p.gear and p.gear[id] end
local function grant(p,item)
 p.gear=p.gear or {};p.gear[item.id]=true
end
function M.buy(p,id)
 local item=M.item(id)
 if not item or not item.price then return false,"Nao vendido na loja." end
 if own(p,id) then return false,"Voce ja possui este item." end
 if p.money<item.price then return false,"Creditos insuficientes." end
 p.money=p.money-item.price;grant(p,item)
 return true,"Comprou: "..item.name
end
function M.craft(p,id)
 local item=M.item(id)
 if not item or not item.recipe then return false,"Receita indisponivel." end
 if own(p,id) then return false,"Voce ja possui este item." end
 if p.money<item.fee then return false,"Creditos insuficientes." end
 local inv=p.inventory or {}
 for name,count in pairs(item.recipe) do if (inv[name] or 0)<count then return false,"Materiais insuficientes." end end
 for name,count in pairs(item.recipe) do inv[name]=inv[name]-count end
 p.money=p.money-item.fee;grant(p,item)
 return true,"Fabricou: "..item.name
end
function M.equip(p,id)
 local item=M.item(id)
 if not item or not own(p,id) then return false,"Item nao adquirido." end
 p.equipment=p.equipment or {};p.equipment[item.slot]=id
 return true,"Equipou: "..item.name
end
function M.bonuses(p)
 local b={attack=0,defense=0,hp=0,mana=0}
 for slot,id in pairs(p.equipment or {}) do
  local item=M.item(id)
  if item and item.slot==slot and own(p,id) then
   for key in pairs(b) do b[key]=b[key]+(item[key] or 0) end
  end
 end
 return b
end
function M.sell(p,name,count)
 if type(count)~="number" or count<1 or count%1~=0 then return false,"Quantidade invalida." end
 local price
 for _,m in ipairs(M.materials) do if m.name==name then price=m.price end end
 if not price or (not p.inventory) or (p.inventory[name] or 0)<count then return false,"Material insuficiente." end
 p.inventory[name]=p.inventory[name]-count;p.money=p.money+price*count
 return true,"Venda: +"..price*count.." creditos."
end
function M.auto(p)
 for i=#M.catalog,1,-1 do
  local item=M.catalog[i]
  local current=M.item((p.equipment or {})[item.slot])
  local key=item.slot=="weapon" and "attack" or "defense"
  if not current or (item[key] or 0)>(current[key] or 0) then
   local ok=own(p,item.id)
   if not ok then if item.recipe then ok=M.craft(p,item.id) else ok=M.buy(p,item.id) end end
   if ok then M.equip(p,item.id) end
  end
 end
end
return M
