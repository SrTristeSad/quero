package.path='app/?.lua;'..package.path
local json=require('json')
local x={messages={{role='user',content='Olá!\n"Tudo bem?"'}},temperature=.3,threads=4}
local y=json.decode(json.encode(x))
assert(y.messages[1].content==x.messages[1].content)
assert(y.temperature==.3 and y.threads==4)
assert(json.decode('"\\uD83D\\uDE00"')=='😀')
assert(not pcall(json.decode,'{"a":}'))
print('JSON: 4 verificacoes passaram')
