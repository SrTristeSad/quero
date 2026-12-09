local C={}
local function clamp(n,a,b) return math.max(a,math.min(b,n)) end
local function int(n,a,b) return type(n)=='number' and n>=a and n<=b and n%1==0 end
function C.new() return {body=370,hygiene=100,illness=0,wet=0} end
function C.weather(day,hour)
    local d=(day-1)%365
    local season,base
    if d<91 then season,base='Primavera',20
    elseif d<182 then season,base='Verão',30
    elseif d<273 then season,base='Outono',16
    else season,base='Inverno',5 end
    local rain=day%17==0 and 2 or day%11==0 and 1 or 0
    local variation=(day%7)-3
    local daytime=(hour>=10 and hour<17) and 5 or (hour<6 or hour>=21) and -4 or 0
    return {season=season,temperature=base+variation+daytime-rain*2,rain=rain,
        label=rain==2 and 'Tempestade' or rain==1 and 'Chuva' or 'Tempo seco'}
end
function C.insulation(s)
    local id=s.gear.armor
    local warmth=id==4 and 8 or id==5 and 2 or 0
    return id>0 and math.floor(warmth*s.gear.condition[id]/100) or 0
end
function C.status(q)
    if q.body<=355 then return 'Frio perigoso' end
    if q.body>=390 then return 'Calor perigoso' end
    if q.illness>0 then return 'Mal-estar' end
    return 'Estável'
end
function C.tick(s,h,outdoors,log)
    local q=s.climate
    for i=0,h-1 do
        if s.health<=0 then break end
        local time=s.hour+i; local day=s.day+math.floor(time/24); local hour=time%24
        local w=C.weather(day,hour)
        if outdoors and w.rain>0 then q.wet=clamp(q.wet+w.rain*15,0,100)
        else q.wet=math.max(0,q.wet-(outdoors and 5 or 20)) end
        local loss=(outdoors and 2 or (hour%4==0 and 1 or 0))
        q.hygiene=math.max(0,q.hygiene-loss)
        local effective=w.temperature+C.insulation(s)-math.floor(q.wet/20)
        local target=370
        if outdoors then
            if effective<15 then target=math.max(340,370-(15-effective)*2)
            elseif effective>34 then target=math.min(405,370+(effective-34)*3) end
            if w.temperature>=34 then s.thirst=math.max(0,s.thirst-1) end
        else
            -- Even the initial shelter provides basic thermal protection.
            if w.temperature<=0 and s.shelter<2 then target=365 end
        end
        local step=outdoors and 4 or 5
        q.body=q.body+clamp(target-q.body,-step,step)
        if q.body<=355 or q.body>=390 then
            s.health=math.max(0,s.health-2)
            if i==0 or i==h-1 then log(s,'A temperatura corporal está perigosa.') end
        end
        if q.illness>0 then
            if q.hygiene>=40 and not outdoors then q.illness=q.illness-1 end
            if q.illness>0 and q.hygiene<40 and hour%6==0 then s.health=math.max(0,s.health-1) end
            if q.illness==0 then log(s,'Você se recuperou do mal-estar.') end
        elseif q.hygiene<=20 and hour==23 then
            q.illness=48; log(s,'A falta de higiene provocou mal-estar.')
        end
    end
end
function C.action(s,id,log)
    local q=s.climate
    if id=='wash' then
        if q.hygiene>=90 then return false,'Sua higiene já está boa.' end
        if s.water<1 then return false,'Sem água para higiene.' end
        s.water=s.water-1; q.hygiene=100
        log(s,'Você cuidou da higiene.')
    elseif id=='treat' then
        if q.illness==0 then return false,'Nenhum mal-estar ativo.' end
        if s.medicine<1 then return false,'Sem medicamentos.' end
        s.medicine=s.medicine-1; q.illness=math.max(0,q.illness-24)
        log(s,'Você tratou o mal-estar. Isso não cura a infecção dos infectados.')
    else return false,'Ação desconhecida.' end
    return true
end
function C.encode(q) return table.concat({q.body,q.hygiene,q.illness,q.wet},'|') end
function C.decode(line)
    local a,b,c,d=(line or ''):match('^(%d+)|(%d+)|(%d+)|(%d+)$')
    a,b,c,d=tonumber(a),tonumber(b),tonumber(c),tonumber(d)
    if not int(a,340,405) or not int(b,0,100) or not int(c,0,48) or not int(d,0,100) then return nil end
    return {body=a,hygiene=b,illness=c,wet=d}
end
return C
