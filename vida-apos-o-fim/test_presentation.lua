local A=require('art')
local S=require('soundscape')
local function same(a,b)
    for k,v in pairs(a) do assert(b[k]==v,k) end
end
local key='kin:12:Eva'
same(A.features(key),A.features(key))
math.randomseed(123); local expected=math.random()
math.randomseed(123)
for i=1,200 do
    local f=A.features('npc:'..i)
    assert(f.skin>=1 and f.skin<=5 and f.style>=1 and f.style<=4)
end
assert(math.random()==expected,'Art must not change simulation RNG')
local depth=0
local function noop() end
local g={push=function() depth=depth+1 end,pop=function() depth=depth-1 end,
    translate=noop,scale=noop,setColor=noop,rectangle=noop,ellipse=noop,
    polygon=noop,line=noop,circle=noop,setLineWidth=noop}
for i=1,20 do A.portrait(g,'npc:'..i,0,0,45,i*4,i%2==0) end
for _,kind in ipairs({'city','shelter','people'}) do
    A.scene(g,kind,0,0,240,100,12,0)
    A.scene(g,kind,0,0,240,100,23,2)
end
assert(depth==0,'Graphics stack must be restored')
for _,kind in ipairs({'click','alert','wind'}) do
    for i=0,839 do local sample=S.sample(kind,i,840); assert(sample>=-1 and sample<=1) end
end
assert(not S.init({})); S.set(2); S.play('alert')
local sources={}
local fake={sound={newSoundData=function(count) return {setSample=function(self,i,v) assert(i>=0 and i<count and v>=-1 and v<=1) end} end},
    audio={newSource=function()
        local src={playing=false,setLooping=function(self,v) self.looping=v end,
            isPlaying=function(self) return self.playing end,
            play=function(self) self.playing=true end,stop=function(self) self.playing=false end}
        sources[#sources+1]=src; return src
    end}}
assert(S.init(fake) and #sources==3)
S.set(2); assert(S.wind:isPlaying() and S.wind.looping)
S.play('click'); assert(S.click:isPlaying())
S.set(0); assert(not S.wind:isPlaying() and not S.click:isPlaying())
S.play('alert'); assert(not S.alert:isPlaying())
print('PASS: deterministic portraits, graphics stack, sound samples and audio fallback')
