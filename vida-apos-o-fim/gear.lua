local G={}
G.items={
    {name='Faca',slot='weapon',power=3,repair=1},
    {name='Machado',slot='weapon',power=5,repair=2},
    {name='Pistola',slot='weapon',power=7,repair=2,ammo=true},
    {name='Casaco reforçado',slot='armor',power=3,repair=1},
    {name='Colete de proteção',slot='armor',power=6,repair=2}
}
G.stances={'Evitar confronto','Defender-se','Enfrentar'}
local function clamp(n,a,b) return math.max(a,math.min(b,n)) end
local function int(n,a,b) return type(n)=='number' and n>=a and n<=b and n%1==0 end
function G.new()
    return {condition={100,0,0,100,0},weapon=1,armor=4,ammo=0,stance=2,wins=0,encounters=0}
end
function G.action(s,action,id,log)
    local g=s.gear
    if action=='stance' then
        if not int(id,1,#G.stances) then return false,'Postura inválida.' end
        g.stance=id; return true
    end
    local item=G.items[id]
    if not item or g.condition[id]==0 then return false,'Equipamento indisponível.' end
    if action=='equip' then
        g[item.slot]=id; log(s,'Equipado: '..item.name..'.')
    elseif action=='repair' then
        if g.condition[id]>=100 then return false,'Equipamento em bom estado.' end
        if s.materials<item.repair then return false,'Materiais insuficientes.' end
        s.materials=s.materials-item.repair
        g.condition[id]=math.min(100,g.condition[id]+35)
        log(s,'Equipamento reparado: '..item.name..'.')
    else return false,'Ação inválida.' end
    return true
end
local function wear(g,id,amount)
    if id==0 then return end
    g.condition[id]=math.max(0,g.condition[id]-amount)
    if g.condition[id]==0 then g[G.items[id].slot]=0 end
end
function G.loot(s,kind,log,random)
    random=random or math.random
    if random(100)>25 then return end
    local g=s.gear
    local pool=kind=='house' and {1,2,4,5} or kind=='market' and {1,3,4} or {4,5}
    local id=pool[random(#pool)]
    if g.condition[id]==0 then
        g.condition[id]=random(45,85)
        log(s,'Equipamento encontrado: '..G.items[id].name..'.')
    elseif id==3 or random(100)<=35 then
        g.ammo=math.min(999,g.ammo+random(1,3))
        log(s,'Você encontrou munição.')
    end
end
-- Abstract RPG resolution: no real-world weapon mechanics.
function G.encounter(s,log,random)
    random=random or math.random
    local g=s.gear; local a=s.character.attrs
    g.encounters=g.encounters+1
    local weapon,armor=g.weapon,g.armor
    local w=G.items[weapon]; local p=G.items[armor]
    local usable=w and (not w.ammo or g.ammo>0)
    local power=usable and math.max(1,math.floor(w.power*g.condition[weapon]/100+.5)) or 0
    local guard=p and math.max(1,math.floor(p.power*g.condition[armor]/100+.5)) or 0
    local stance=g.stance
    local chance=clamp(30+s.skill*4+a.agility*2+(stance==1 and 15 or a.strength*2+power*4+(stance==3 and 8 or 0)),15,90)
    if stance~=1 and usable then
        if w.ammo then g.ammo=g.ammo-1 end
        wear(g,weapon,random(4,9)+(stance==3 and 3 or 0))
    end
    if random(100)<=chance then
        if stance==1 then log(s,'Você evitou os infectados.')
        else g.wins=g.wins+1; log(s,'Você venceu o confronto contra infectados.') end
        return {damage=0,infected=false,escaped=stance==1}
    end
    local damage=math.max(2,random(8,24)-math.floor(a.endurance/2)-guard-(stance==1 and 3 or stance==2 and 2 or 0))
    if armor~=0 then wear(g,armor,random(5,12)) end
    local infected=random(100)<=math.max(2,8-guard)
    log(s,'Confronto com infectados: -'..damage..' de saúde.')
    return {damage=damage,infected=infected,escaped=true}
end
function G.encode(g)
    local row={g.weapon,g.armor,g.ammo,g.stance,g.wins,g.encounters}
    for _,v in ipairs(g.condition) do row[#row+1]=v end
    return table.concat(row,'|')
end
function G.decode(line)
    local a={}
    for v in (line or ''):gmatch('[^|]+') do
        local n=tonumber(v); if not int(n,0,1000000000) then return nil end
        a[#a+1]=n
    end
    if #a~=11 or not int(a[1],0,3) or (a[2]~=0 and not int(a[2],4,5)) or a[3]>999 or not int(a[4],1,3) or a[5]>a[6] then return nil end
    local g={weapon=a[1],armor=a[2],ammo=a[3],stance=a[4],wins=a[5],encounters=a[6],condition={}}
    for i=1,#G.items do if a[6+i]>100 then return nil end; g.condition[i]=a[6+i] end
    if (g.weapon>0 and g.condition[g.weapon]==0) or (g.armor>0 and g.condition[g.armor]==0) then return nil end
    return g
end
return G
