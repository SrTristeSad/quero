-- Runs inside the fused executable, with no window or graphics dependency.
local json=require('json')
function love.run()
 local report=os.getenv('LOCALAI_SELFTEST')
 local function run()
  require('love.thread')
  require('love.timer')
  local bridge=require('bridge')
  local req,res=love.thread.getChannel('req'),love.thread.getChannel('res')
  local worker=love.thread.newThread('worker.lua'); worker:start()
  local function receive()
   local deadline=love.timer.getTime()+120
   repeat
    local err=worker:getError(); if err then error(err) end
    local raw=res:pop(); if raw then local r=json.decode(raw); if r.error then error(r.error) end; return r end
    love.timer.sleep(.05)
   until love.timer.getTime()>deadline
   error('Timeout waiting for native worker')
  end
  assert(receive().ready,'Worker did not load model')
  bridge.lib.ai_reset_cancel()
  req:push(json.encode({messages={{role='system',content='Answer with a single digit.'},{role='user',content='What is 2 + 2?'}},threads=2,max_new=32,temperature=0}))
  local r=receive(); req:push('quit'); worker:wait()
  assert(r.reply and r.reply:match('%S'),'Empty inference response')
  local answer=r.reply:lower()
  assert(answer:match('%f[%d]4%f[%D]') or answer:match('%f[%a]four%f[%A]'),'Incorrect arithmetic answer: '..r.reply)
  return r.reply
 end
 local ok,msg=xpcall(run,debug.traceback)
 local f=assert(io.open(report,'wb')); f:write(ok and 'PASS\n' or 'FAIL\n',tostring(msg)); f:close()
 return function() return ok and 0 or 1 end
end
