function love.conf(t)
 if os.getenv('LOCALAI_SELFTEST') then t.window=false; t.modules.graphics=false; t.modules.window=false; t.modules.audio=false; t.modules.joystick=false; t.modules.physics=false; t.modules.video=false; return end
 t.identity='lua-local-ai-windows'; t.version='11.5'; t.window.title='Lua Local AI - Windows'; t.window.width=1000; t.window.height=720; t.window.minwidth=680; t.window.minheight=540; t.window.resizable=true; t.modules.physics=false; t.modules.audio=false; t.modules.joystick=false; t.console=false
end
