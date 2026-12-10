/* Embedded Lua for trusted local game scripts. GPL-2.0. */
#include <stdio.h>
#include <string.h>
#include <lua.h>
#include <lauxlib.h>
#include <lualib.h>
#include "doomdef.h"
#include "doomstat.h"
#include "i_system.h"
#include "m_argv.h"
#include "lua_game.h"

static lua_State *L;
static char message[160];
static int smoke_ticks, smoke_callbacks;
extern unsigned long EL_RenderedFrames;
static int script_loaded;
static int active(void) {
    return gamestate==GS_LEVEL && playeringame[consoleplayer] && players[consoleplayer].mo && !demoplayback && !demorecording && !netgame;
}
static void field(lua_State *s,const char *key,int n) {
    lua_pushinteger(s,n); lua_setfield(s,-2,key);
}
static int l_player(lua_State *s) {
    player_t *p;
    if(!active()) { lua_pushnil(s); return 1; }
    p=&players[consoleplayer];
    lua_newtable(s);
    field(s,"health",p->health); field(s,"armor",p->armorpoints);
    field(s,"map",gamemap); field(s,"episode",gameepisode); field(s,"tick",gametic);
    field(s,"kills",p->killcount); field(s,"items",p->itemcount); field(s,"secrets",p->secretcount);
    return 1;
}
static int l_message(lua_State *s) {
    const char *m=luaL_checkstring(s,1);
    if(active()) { snprintf(message,sizeof(message),"%s",m); players[consoleplayer].message=message; }
    return 0;
}
static int l_heal(lua_State *s) {
    lua_Integer n=luaL_checkinteger(s,1); player_t *p;
    if(n<0||n>100) return luaL_error(s,"heal must be 0..100");
    if(!active()) { lua_pushboolean(s,0); return 1; }
    p=&players[consoleplayer];
    if(p->health<=0) { lua_pushboolean(s,0); return 1; }
    if(p->health<100) {
        p->health+=(int)n; if(p->health>100) p->health=100;
        p->mo->health=p->health;
    }
    lua_pushboolean(s,1); return 1;
}
static void disable(void) {
    fprintf(stderr,"Lua: %s\n",lua_tostring(L,-1)?lua_tostring(L,-1):"unknown error");
    lua_close(L); L=NULL; script_loaded=0;
}
void EL_LuaInit(void) {
    int i; const char *path="scripts/main.lua";
    if(M_CheckParm("-nolua")) return;
    i=M_CheckParm("-lua"); if(i && i+1<myargc) path=myargv[i+1];
    L=luaL_newstate(); if(!L) I_Error("Could not create Lua state");
    luaL_openlibs(L);
    lua_newtable(L);
    lua_pushcfunction(L,l_player); lua_setfield(L,-2,"player");
    lua_pushcfunction(L,l_message); lua_setfield(L,-2,"message");
    lua_pushcfunction(L,l_heal); lua_setfield(L,-2,"heal");
    lua_setglobal(L,"doom");
    if(luaL_loadfile(L,path)!=LUA_OK || lua_pcall(L,0,0,0)!=LUA_OK) { disable(); return; }
    script_loaded=1;
    printf("Lua loaded: %s (%s)\n",path,LUA_VERSION);
}
void EL_LuaTick(void) {
    if(!active()||paused||menuactive) return;
    if(L) {
        lua_getglobal(L,"on_tick");
        if(lua_isfunction(L,-1)) {
            lua_pushinteger(L,gametic);
            if(lua_pcall(L,1,0,0)!=LUA_OK) disable();
            else smoke_callbacks++;
        } else lua_pop(L,1);
    }
    if(M_CheckParm("-smoketest") && ++smoke_ticks>=105) {
        if(!script_loaded || smoke_callbacks<105) I_Error("Smoke test: Lua callback did not complete 105 times");
        if(!EL_RenderedFrames) I_Error("Smoke test: no rendered frames");
        printf("SMOKE_OK: 105 level ticks, %d Lua callbacks, %lu rendered frames\n",smoke_callbacks,EL_RenderedFrames); fflush(stdout); I_Quit();
    }
}
void EL_LuaShutdown(void) { if(L) lua_close(L); L=NULL; }
