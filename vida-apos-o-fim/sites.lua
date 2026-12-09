local S={}
-- Supplies represent recoverable caches, not the entire physical stock of a location.
S.defs={
    {capacity=18,recovery=2,interval=2,base=20},
    {capacity=20,recovery=2,interval=3,base=30},
    {capacity=24,recovery=3,interval=3,base=35}
}
function S.new()
    local sites={}
    for i,d in ipairs(S.defs) do sites[i]={stock=d.capacity,infestation=d.base} end
    return sites
end
function S.amount(s,id,requested,room)
    local q=s.sites[id]
    return math.min(q.stock,requested,room or requested)
end
function S.collect(s,id,requested,room)
    local amount=S.amount(s,id,requested,room)
    local q=s.sites[id]
    q.stock=q.stock-amount
    q.infestation=math.min(90,q.infestation+5)
    return amount
end
function S.risk(s,id)
    return s.sites[id].infestation
end
function S.daily(s)
    for i,d in ipairs(S.defs) do
        local q=s.sites[i]
        if s.day%d.interval==0 then q.stock=math.min(d.capacity,q.stock+d.recovery) end
        if s.day%2==0 then
            if q.infestation>d.base then q.infestation=math.max(d.base,q.infestation-2)
            elseif q.infestation<d.base then q.infestation=math.min(d.base,q.infestation+2) end
        end
    end
end
function S.encode(sites)
    local row={}
    for _,q in ipairs(sites) do
        row[#row+1]=q.stock; row[#row+1]=q.infestation
    end
    return table.concat(row,'|')
end
function S.decode(line)
    local a={}
    if type(line)~='string' or not line:match('^%d+|%d+|%d+|%d+|%d+|%d+$') then return nil end
    for v in line:gmatch('[^|]+') do a[#a+1]=tonumber(v) end
    local sites={}
    for i,d in ipairs(S.defs) do
        local stock,infestation=a[2*i-1],a[2*i]
        if stock>d.capacity or infestation<d.base or infestation>90 then return nil end
        sites[i]={stock=stock,infestation=infestation}
    end
    return sites
end
return S
