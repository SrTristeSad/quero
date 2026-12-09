local F={}
local function integer(n,a,b) return type(n)=='number' and n>=a and n<=b and n%1==0 end
function F.new() return {garden=0,collector=0,growth=0,harvests=0} end
function F.season(day)
    local d=(day-1)%365
    if d<91 then return 'Primavera',4 end
    if d<182 then return 'Verão',3 end
    if d<273 then return 'Outono',5 end
    return 'Inverno',4
end
function F.cost(s,id)
    local f=s.farm
    if id=='garden' then return 3+f.garden,2,1 end
    if id=='collector' then return 4+f.collector,0,0 end
end
function F.upgrade(s,id,log)
    if id~='garden' and id~='collector' then return false,'Construção desconhecida.' end
    local f=s.farm
    if f[id]>=s.shelter or f[id]>=5 then return false,'Reforce o abrigo para ampliar a produção.' end
    local materials,food,water=F.cost(s,id)
    if s.materials<materials or s.food<food or s.water<water then return false,'Recursos insuficientes para construir.' end
    s.materials=s.materials-materials; s.food=s.food-food; s.water=s.water-water
    f[id]=f[id]+1
    log(s,(id=='garden' and 'Horta ampliada para o nível ' or 'Captação de água ampliada para o nível ')..f[id]..'.')
    return true
end
function F.daily(s,log)
    local f=s.farm
    local _,rain=F.season(s.day)
    if f.collector>0 then
        local amount=rain*f.collector
        s.water=s.water+amount
        log(s,'Captação: +'..amount..' águas.')
    end
    if f.garden>0 then
        if s.water>=f.garden then
            s.water=s.water-f.garden; f.growth=f.growth+1
            if f.growth>=4 then
                local amount=8*f.garden
                s.food=s.food+amount; f.harvests=f.harvests+1; f.growth=0
                log(s,'Colheita: +'..amount..' alimentos.')
            end
        else
            log(s,'Horta sem água: crescimento pausado.')
        end
    end
end
function F.encode(f)
    return table.concat({f.garden,f.collector,f.growth,f.harvests},'|')
end
function F.decode(line,shelter)
    if not line then return nil end
    local a,b,c,d=line:match('^(%d+)|(%d+)|(%d+)|(%d+)$')
    a,b,c,d=tonumber(a),tonumber(b),tonumber(c),tonumber(d)
    if not integer(a,0,math.min(5,shelter)) or not integer(b,0,math.min(5,shelter)) or not integer(c,0,3) or not integer(d,0,1000000000) or (a==0 and c~=0) then return nil end
    return {garden=a,collector=b,growth=c,harvests=d}
end
return F
