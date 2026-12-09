local S={mode=1,ready=false}
S.labels={'Desligado','Efeitos','Efeitos + ambiente'}
local rate=12000
function S.sample(kind,i,count)
    local t=i/rate
    if kind=='click' then return .15*math.sin(2*math.pi*520*t)*math.max(0,1-i/count) end
    if kind=='alert' then return .12*(math.sin(2*math.pi*240*t)+.35*math.sin(2*math.pi*360*t))*math.sin(math.pi*i/count)^2 end
    -- Original synthesized wind, periodic at loop boundaries.
    return .035*(math.sin(2*math.pi*37*t)+.5*math.sin(2*math.pi*53*t))*(.6+.4*math.sin(2*math.pi*.5*t))
end
function S.init(love)
    local ok=pcall(function()
        local function make(kind,seconds)
            local count=math.floor(rate*seconds)
            local data=love.sound.newSoundData(count,rate,16,1)
            for i=0,count-1 do data:setSample(i,S.sample(kind,i,count)) end
            return love.audio.newSource(data,'static')
        end
        S.click=make('click',.07); S.alert=make('alert',.3); S.wind=make('wind',2)
        S.wind:setLooping(true)
    end)
    S.ready=ok
    return ok
end
function S.set(mode)
    if type(mode)~='number' or mode%1~=0 or mode<0 or mode>2 then mode=1 end
    S.mode=mode
    if S.ready then pcall(function()
        if mode==2 then if not S.wind:isPlaying() then S.wind:play() end else S.wind:stop() end
        if mode==0 then S.click:stop(); S.alert:stop() end
    end) end
end
function S.play(kind)
    if not S.ready or S.mode==0 then return end
    local source=S[kind]
    if source then pcall(function() source:stop(); source:play() end) end
end
return S
