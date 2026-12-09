local C={}
local function clamp(v) return math.max(0,math.min(100,v)) end
-- Advance only whole hours. Callbacks preserve world simulation and death handling.
function C.run(s,h,outdoors,weather,daily,death)
    local elapsed=0
    for i=1,h do
        if s.health<=0 then break end
        weather(s,1,outdoors)
        s.hunger=clamp(s.hunger-1.5)
        s.thirst=clamp(s.thirst-2)
        s.energy=clamp(s.energy-math.max(1,2-(s.character.attrs.endurance-3)*.1))
        if s.hunger==0 then s.health=clamp(s.health-2) end
        if s.thirst==0 then s.health=clamp(s.health-3) end
        if s.infected==1 then s.health=clamp(s.health-2) end
        s.hour=s.hour+1; elapsed=elapsed+1
        if s.hour>=24 then
            s.hour=0; s.day=s.day+1
            daily(s)
        end
        if s.health<=0 then break end
    end
    if s.health<=0 and s.dead==0 then death(s) end
    return elapsed
end
return C
