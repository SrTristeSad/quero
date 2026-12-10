/* SDL2 timer and process layer. GPL-2.0. */
#define SDL_MAIN_HANDLED
#include <SDL.h>
#include <stdlib.h>
#include <stdio.h>
#include <stdarg.h>
#include "doomdef.h"
#include "i_system.h"
#include "i_video.h"
#include "i_sound.h"
#include "d_net.h"
#include "m_misc.h"
#include "lua_game.h"
int mb_used=32;
static ticcmd_t emptycmd;
ticcmd_t *I_BaseTiccmd(void) { return &emptycmd; }
void I_Tactile(int on,int off,int total) {(void)on;(void)off;(void)total;}
int I_GetHeapSize(void) { return mb_used*1024*1024; }
byte *I_ZoneBase(int *size) {
    byte *p; *size=I_GetHeapSize(); p=malloc(*size);
    if (!p) I_Error("Out of memory");
    return p;
}
int I_GetTime(void) {
    static Uint64 start; Uint64 now=SDL_GetTicks64();
    if (!start) start=now;
    return (int)((now-start)*TICRATE/1000);
}
void I_Init(void) {
    SDL_SetMainReady();
    if(SDL_Init(SDL_INIT_TIMER)<0) I_Error("SDL timer: %s",SDL_GetError());
    I_InitSound();
    EL_LuaInit();
}
void I_Quit(void) {
    D_QuitNetGame();
    EL_LuaShutdown();
    I_ShutdownSound(); I_ShutdownMusic();
    M_SaveDefaults(); I_ShutdownGraphics(); SDL_Quit(); exit(0);
}
void I_WaitVBL(int count) { if(count>0) SDL_Delay((Uint32)(count*1000/70)); }
void I_BeginRead(void) {}
void I_EndRead(void) {}
byte *I_AllocLow(int length) {
    byte *p=calloc(1,length); if(!p) I_Error("Out of memory"); return p;
}
void I_Error(char *fmt,...) {
    va_list ap;
    va_start(ap,fmt); fprintf(stderr,"Error: "); vfprintf(stderr,fmt,ap); va_end(ap);
    fprintf(stderr,"\n"); fflush(stderr);
    I_ShutdownSound(); I_ShutdownGraphics(); SDL_Quit(); exit(1);
}
