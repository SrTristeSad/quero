local S=require('save_store')
local files={}
local failPath=nil
local fs={read=function(p) return files[p] end,getInfo=function(p) return files[p] and {} end,
    write=function(p,v) if p==failPath then files[p]='partial'; return false end; files[p]=v; return true end,
    remove=function(p) files[p]=nil; return true end}
local codec={encode=function(s) return 'save:'..s.id end,decode=function(data)
    local id=data:match('^save:(%d+)$'); if id then return {id=tonumber(id)} end
end}
assert(not S.exists(fs))
assert(S.save(fs,codec,{id=1}))
assert(S.exists(fs) and S.load(fs,codec).id==1)
assert(S.save(fs,codec,{id=2}))
assert(files[S.paths.backup]=='save:1')
assert(not S.save(fs,codec,{id='invalid'}))
assert(S.load(fs,codec).id==2)
failPath=S.paths.stage
assert(not S.save(fs,codec,{id=3}))
assert(S.load(fs,codec).id==2)
failPath=S.paths.main
assert(not S.save(fs,codec,{id=3}))
local recovered,source=S.load(fs,codec)
assert(recovered.id==2 and source=='backup')
failPath=nil
assert(S.save(fs,codec,{id=4}))
assert(S.load(fs,codec).id==4)
assert(files[S.paths.backup]=='save:2')
files[S.paths.main]='broken'; files[S.paths.backup]='broken'; files[S.paths.stage]='save:5'
assert(S.load(fs,codec).id==5)
assert(S.save(fs,codec,{id=6}))
assert(files[S.paths.backup]=='save:5')
files[S.paths.main]='broken'; files[S.paths.backup]='broken'; files[S.paths.stage]=nil
assert(not S.load(fs,codec))
print('PASS: save verification, rollback, invalid state, interrupted writes and recovery')
