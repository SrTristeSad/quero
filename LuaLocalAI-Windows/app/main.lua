if os.getenv('LOCALAI_SELFTEST') then require('selftest'); return end
local json=require('json'); local utf8=require('utf8'); local g=love.graphics
local history, cfg={}, {system='Responda em portugues brasileiro.',temperature=.3,threads=4,max_new=256}
local draft, status, ready, busy, settings, scroll, maxScroll, follow='', 'Preparando modelo local...',false,false,false,0,0,true
local req,res,worker,bridge; local buttons={}; local font,small,heading; local drag
local colors={bg={.95,.96,.98},white={1,1,1},ink={.1,.15,.2},muted={.35,.4,.47},blue={.16,.36,.77},light={.87,.92,1}}
local function fill(c,x,y,w,h,r) g.setColor(c); g.rectangle('fill',x,y,w,h,r or 0,r or 0) end
local function text(s,x,y,w,f,c) g.setFont(f or font); g.setColor(c or colors.ink); g.printf(s,x,y,w) end
local function save() love.filesystem.write('chat.json',json.encode(history)); love.filesystem.write('config.json',json.encode(cfg)) end
local function load(name) local s=love.filesystem.read(name); if s then local ok,v=pcall(json.decode,s); if ok and type(v)=='table' then return v end end end
local function button(s,x,y,w,h,fn,primary,disabled) fill(disabled and colors.light or primary and colors.blue or colors.white,x,y,w,h,8); g.setFont(small); g.setColor(primary and not disabled and colors.white or colors.ink); g.printf(s,x,y+(h-small:getHeight())/2,w,'center'); if not disabled then buttons[#buttons+1]={x,y,w,h,fn} end end
local function focus() love.keyboard.setTextInput(true) end
local function send()
 if busy or not ready or not draft:match('%S') then return end
 local m={role='user',content=draft}; if history[#history] and history[#history].role=='user' then table.remove(history) end; history[#history+1]=m; draft=''; save(); follow=true
 local messages={{role='system',content=cfg.system}}; for i=math.max(1,#history-12),#history do messages[#messages+1]=history[i] end
 bridge.lib.ai_reset_cancel(); req:push(json.encode({messages=messages,threads=cfg.threads,max_new=cfg.max_new,temperature=cfg.temperature})); busy=true; status='Gerando resposta...'; focus()
end
function love.load()
 font=g.newFont(17); small=g.newFont(14); heading=g.newFont(24); love.keyboard.setKeyRepeat(true); focus()
 local c=load('config.json'); if c then for k,v in pairs(cfg) do if type(c[k])==type(v) then cfg[k]=c[k] end end end
 history=load('chat.json') or {}; if history[#history] and history[#history].role=='user' then draft=history[#history].content; table.remove(history) end; req=love.thread.getChannel('req'); res=love.thread.getChannel('res'); req:clear(); res:clear()
 local ok,b=pcall(require,'bridge'); if not ok then status='Motor nativo indisponivel: '..tostring(b); return end; bridge=b
 worker=love.thread.newThread('worker.lua'); worker:start()
end
function love.update()
 if not res then return end; local raw=res:pop(); if raw then local r=json.decode(raw); if r.ready then ready=true; status='Offline - modelo pronto' elseif r.error then status=r.error; if busy and history[#history] and history[#history].role=='user' then draft=history[#history].content; table.remove(history); save() end; busy=false else busy=false; if r.reply and r.reply~='' then history[#history+1]={role='assistant',content=r.reply}; save(); follow=true; status='Offline - modelo pronto' else if history[#history] and history[#history].role=='user' then if draft=='' then draft=history[#history].content end; table.remove(history); save() end; status='Geracao interrompida.' end end end
 if worker and worker:getError() then status=worker:getError(); busy=false; ready=false end
end
function love.draw()
 buttons={}; local w,h=g.getDimensions(); local pad=12; local top=100; local bottom=h-120
 g.clear(colors.bg); fill(colors.white,0,0,w,top); text('Lua Local AI',pad,10,w-24,heading); text(ready and 'LFM2.5 350M  /  Offline' or 'LFM2.5 350M',pad,40,w-24,small,colors.muted)
 button(settings and 'Voltar' or 'Ajustes',w-92,8,80,35,function() settings=not settings; focus() end)
 button('Nova conversa',pad,65,125,30,function() history={}; draft=''; save(); follow=true end,false,busy)
 button('Copiar resposta',w-138,65,126,30,function() for i=#history,1,-1 do if history[i].role=='assistant' then love.system.setClipboardText(history[i].content); break end end end)
 if settings then
  text('Personalidade / instruções',pad,top+12,w-24); fill(colors.white,pad,top+40,w-24,110,8); g.setScissor(pad+8,top+48,w-40,94); text(cfg.system,pad+8,top+48,w-40); g.setScissor(); buttons[#buttons+1]={pad,top+40,w-24,110,focus}
  text('Temperatura: '..string.format('%.1f',cfg.temperature),pad,top+165,w-24); button('-',pad,top+193,50,36,function() cfg.temperature=math.max(0,cfg.temperature-.1); save() end); button('+',pad+60,top+193,50,36,function() cfg.temperature=math.min(1.5,cfg.temperature+.1); save() end)
  text('Threads da CPU: '..cfg.threads,pad,top+245,w-24); button('-',pad,top+273,50,36,function() cfg.threads=math.max(1,cfg.threads-1); save() end); button('+',pad+60,top+273,50,36,function() cfg.threads=math.min(16,cfg.threads+1); save() end)
  button('Salvar',pad,top+325,w-24,40,function() save(); settings=false; focus() end,true); return
 end
 local layout,total={},8; local bw=math.min(720,math.floor(w*.75)); for i,m in ipairs(history) do local _,lines=font:getWrap(m.content,bw-20); local bh=math.max(60,#lines*font:getHeight()+38); layout[i]={y=total,h=bh}; total=total+bh+8 end
 maxScroll=math.max(0,total-math.max(1,bottom-top)); if follow then scroll=maxScroll end; scroll=math.max(0,math.min(maxScroll,scroll))
 g.setScissor(0,top,w,math.max(1,bottom-top)); if #history==0 then text('Converse com sua IA local.',pad,top+25,w-24,heading); text('Nenhuma mensagem sai do computador.',pad,top+65,w-24,small,colors.muted) end
 for i,m in ipairs(history) do local b=layout[i]; local y=top+b.y-scroll; local user=m.role=='user'; local x=user and w-bw-12 or 12; if y+b.h>top and y<bottom then fill(user and colors.light or colors.white,x,y,bw,b.h,10); text(user and 'Você' or 'IA',x+10,y+6,bw-20,small,colors.muted); text(m.content,x+10,y+25,bw-20) end end; g.setScissor()
 text(status,pad,bottom+3,w-24,small,colors.muted); fill(colors.white,pad,h-84,w-104,68,10); g.setScissor(pad+8,h-76,w-120,52); local _,lines=font:getWrap(draft,w-120); text(draft=='' and 'Mensagem...' or draft,pad+8,h-76-math.max(0,#lines*font:getHeight()-52),w-120,font,draft=='' and colors.muted or colors.ink); g.setScissor(); buttons[#buttons+1]={pad,h-84,w-104,68,focus}
 button(busy and 'Parar' or 'Enviar',w-84,h-84,72,68,busy and function() bridge.lib.ai_cancel() end or send,true,not ready)
end
local function hit(x,y) for i=#buttons,1,-1 do local b=buttons[i]; if x>=b[1] and y>=b[2] and x<=b[1]+b[3] and y<=b[2]+b[4] then b[5](); return true end end end
function love.mousepressed(x,y,b,istouch) if b==1 and not istouch then hit(x,y) end end
function love.touchpressed(id,x,y) drag={id=id,x=x,y=y,start=y} end
function love.touchmoved(id,x,y) if drag and drag.id==id and not settings and drag.start>100 and drag.start<g.getHeight()-120 then scroll=math.max(0,math.min(maxScroll,scroll+drag.y-y)); follow=scroll>=maxScroll-2; drag.y=y end end
function love.touchreleased(id,x,y) if drag and drag.id==id then if math.abs(y-drag.start)<12 and math.abs(x-drag.x)<12 then hit(x,y) end; drag=nil end end
function love.wheelmoved(_,y) scroll=math.max(0,math.min(maxScroll,scroll-y*40)); follow=scroll>=maxScroll-2 end
function love.textinput(s) if settings then cfg.system=cfg.system..s else draft=draft..s end end
function love.keypressed(k)
 local ctrl=love.keyboard.isDown('lctrl','rctrl')
 local shift=love.keyboard.isDown('lshift','rshift')
 local v=settings and cfg.system or draft
 local function set(s) if settings then cfg.system=s else draft=s end end
 if ctrl and k=='v' then set(v..(love.system.getClipboardText() or ''))
 elseif ctrl and k=='l' then set('')
 elseif k=='backspace' then local p=utf8.offset(v,-1); if p then set(v:sub(1,p-1)) end
 elseif k=='return' or k=='kpenter' then if settings or shift then set(v..'\n') else send() end
 elseif k=='escape' then if busy and bridge then bridge.lib.ai_cancel() else settings=false end end
end
function love.quit() save(); if bridge then bridge.lib.ai_cancel() end; if req then req:push('quit') end; if worker then worker:wait() end end
