local codec=require('save_codec')
local store=require('save_store')
local raw=codec.encode({text='linha\n\t"\\'..string.char(0,31,127)..' ação',n=-15,flag=false})
local obj=assert(codec.decode(raw)); assert(obj.text=='linha\n\t"\\'..string.char(0,31,127)..' ação' and obj.n==-15 and obj.flag==false)
assert(not codec.decode(raw..' junk'))
assert(not codec.decode('{["x"]=1,["x"]=2,}'))
assert(not codec.decode('return os.execute("bad")'))
assert(not codec.decode('{["a"]=9007199254740992,}'))
assert(not pcall(codec.encode,{n=math.huge}))
local cycle={}; cycle.self=cycle; assert(not pcall(codec.encode,cycle))
local mem={}; local blocked={}
local fs={read=function(path) return mem[path] end,write=function(path,data) if blocked[path] then return false end; mem[path]=data; return true end}
local simple={encode=codec.encode,decode=function(v) local x=codec.decode(v); if type(x)=='table' and type(x.age)=='number' then return x end end}
local _,status=store.load(fs,simple); assert(status=='missing')
assert(store.save(fs,simple,{age=6})); assert(store.save(fs,simple,{age=7}))
local primary=mem['life.save']; blocked['life.backup']=true
assert(not store.save(fs,simple,{age=8}) and mem['life.save']==primary); blocked['life.backup']=nil
mem['life.save']='broken'; local recovered,source=store.load(fs,simple); assert(recovered.age==6 and source=='backup')
assert(store.save(fs,simple,{age=9})); assert(mem['life.corrupt']=='broken')
mem['life.save']='bad again'; assert(store.save(fs,simple,{age=10})); assert(mem['life.corrupt.2']=='bad again')
mem['life.save']='bad'; mem['life.backup']='bad'; local value,source2=store.load(fs,simple); assert(not value and source2=='corrupt')
assert(not store.save(fs,simple,{wrong=true}))
print('PASS: codec round-trip, malformed data, backup, recovery, failed writes')
