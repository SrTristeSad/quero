local ffi=require('ffi')
ffi.cdef[[int ai_load(const char *); const char *ai_error(void); const char *ai_chat(const char **,const char **,int,int,int,float); void ai_cancel(void); void ai_reset_cancel(void);]]
local path=love.filesystem.getSourceBaseDirectory()..'/localai.dll'
return {ffi=ffi,lib=ffi.load(path)}
