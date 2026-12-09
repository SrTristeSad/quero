local N={MAX_LIVING=40,MAX_RECORDS=4096}
N.COUNCIL=N.MAX_RECORDS+1
function N.living(people)
    local count=0
    for _,n in ipairs(people) do if n.status~='dead' then count=count+1 end end
    return count
end
function N.list(people,filter)
    local out={}
    for _,n in ipairs(people) do
        if filter=='all' or (filter=='dead' and n.status=='dead') or (filter=='living' and n.status~='dead') then
            out[#out+1]=n
        end
    end
    return out
end
-- Return an existing visitor, or the next unused identity. Dead IDs are never reused.
function N.visit(people,random,reserved)
    reserved=reserved or 0
    local away,living={},0
    for _,n in ipairs(people) do
        if n.status~='dead' then living=living+1 end
        if n.status=='away' then away[#away+1]=n end
    end
    local canCreate=living+reserved<N.MAX_LIVING and #people+reserved<N.MAX_RECORDS
    if #away>0 and (not canCreate or random(100)<=45) then
        return away[random(#away)],nil
    end
    if canCreate then return nil,#people+1 end
    return nil,nil
end
function N.leader(value,legacy)
    if legacy and value==41 then return N.COUNCIL end
    return value
end
return N
