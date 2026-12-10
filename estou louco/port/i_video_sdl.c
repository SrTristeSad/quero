/* SDL2 platform layer for the original Doom engine. GPL-2.0. */
#define SDL_MAIN_HANDLED
#include <SDL.h>
#include <stdint.h>
#include <string.h>
#include "doomdef.h"
#include "doomstat.h"
#include "i_system.h"
#include "i_video.h"
#include "v_video.h"
#include "d_main.h"
#include "m_argv.h"
#include "w_wad.h"
#include "z_zone.h"

unsigned long EL_RenderedFrames;
static SDL_Window *window;
static SDL_Renderer *renderer;
static SDL_Texture *texture;
static uint32_t palette32[256], pixels[SCREENWIDTH * SCREENHEIGHT];
static unsigned char held[256];
static int mousebuttons, relative;
extern boolean menuactive;

static int translate(SDL_Keycode key)
{
    switch (key) {
    case SDLK_LEFT: return KEY_LEFTARROW;
    case SDLK_RIGHT: return KEY_RIGHTARROW;
    case SDLK_UP: return KEY_UPARROW;
    case SDLK_DOWN: return KEY_DOWNARROW;
    case SDLK_ESCAPE: return KEY_ESCAPE;
    case SDLK_RETURN: case SDLK_KP_ENTER: return KEY_ENTER;
    case SDLK_TAB: return KEY_TAB;
    case SDLK_BACKSPACE: case SDLK_DELETE: return KEY_BACKSPACE;
    case SDLK_PAUSE: return KEY_PAUSE;
    case SDLK_LSHIFT: case SDLK_RSHIFT: return KEY_RSHIFT;
    case SDLK_LCTRL: case SDLK_RCTRL: return KEY_RCTRL;
    case SDLK_LALT: case SDLK_RALT: return KEY_RALT;
    case SDLK_F1: return KEY_F1;
    case SDLK_F2: return KEY_F2;
    case SDLK_F3: return KEY_F3;
    case SDLK_F4: return KEY_F4;
    case SDLK_F5: return KEY_F5;
    case SDLK_F6: return KEY_F6;
    case SDLK_F7: return KEY_F7;
    case SDLK_F8: return KEY_F8;
    case SDLK_F9: return KEY_F9;
    case SDLK_F10: return KEY_F10;
    case SDLK_F11: return KEY_F11;
    case SDLK_F12: return KEY_F12;
    default: return key >= 32 && key <= 126 ? (int)key : 0;
    }
}
static void postkey(int k, int down)
{
    event_t ev;
    if (!k) return;
    held[k] = down;
    ev.type = down ? ev_keydown : ev_keyup;
    ev.data1 = k; ev.data2 = ev.data3 = 0;
    D_PostEvent(&ev);
}
static void postmouse(int x, int y)
{
    event_t ev;
    ev.type = ev_mouse; ev.data1 = mousebuttons;
    ev.data2 = x * 4; ev.data3 = -y * 4;
    D_PostEvent(&ev);
}
static void release_inputs(void)
{
    int i;
    for (i=0;i<256;i++) if (held[i]) postkey(i,0);
    mousebuttons=0; postmouse(0,0);
}
void I_InitGraphics(void)
{
    int flags = SDL_WINDOW_RESIZABLE;
    if (M_CheckParm("-fullscreen")) flags |= SDL_WINDOW_FULLSCREEN_DESKTOP;
    if (M_CheckParm("-smoketest")) flags |= SDL_WINDOW_HIDDEN;
    SDL_SetHint(SDL_HINT_RENDER_SCALE_QUALITY,"0");
    if (SDL_InitSubSystem(SDL_INIT_VIDEO) < 0) I_Error("SDL video: %s",SDL_GetError());
    window=SDL_CreateWindow("Estou Louco",SDL_WINDOWPOS_CENTERED,SDL_WINDOWPOS_CENTERED,960,720,flags);
    if (!window) I_Error("Window: %s",SDL_GetError());
    renderer=SDL_CreateRenderer(window,-1,SDL_RENDERER_ACCELERATED|SDL_RENDERER_PRESENTVSYNC);
    if (!renderer) renderer=SDL_CreateRenderer(window,-1,SDL_RENDERER_SOFTWARE);
    if (!renderer) I_Error("Renderer: %s",SDL_GetError());
    SDL_RenderSetLogicalSize(renderer,320,240);
    texture=SDL_CreateTexture(renderer,SDL_PIXELFORMAT_ARGB8888,SDL_TEXTUREACCESS_STREAMING,SCREENWIDTH,SCREENHEIGHT);
    if (!texture) I_Error("Texture: %s",SDL_GetError());
    I_SetPalette(W_CacheLumpName("PLAYPAL",PU_CACHE));
}
void I_ShutdownGraphics(void)
{
    if (texture) SDL_DestroyTexture(texture);
    if (renderer) SDL_DestroyRenderer(renderer);
    if (window) SDL_DestroyWindow(window);
    texture=NULL; renderer=NULL; window=NULL;
    SDL_QuitSubSystem(SDL_INIT_VIDEO);
}
void I_StartFrame(void) {}
void I_StartTic(void)
{
    SDL_Event e;
    int grab = window && gamestate == GS_LEVEL && !menuactive && !paused && !demoplayback && (SDL_GetWindowFlags(window)&SDL_WINDOW_INPUT_FOCUS);
    int dx=0,dy=0;
    if (grab != relative) { SDL_SetRelativeMouseMode(grab?SDL_TRUE:SDL_FALSE); relative=grab; }
    while (SDL_PollEvent(&e)) {
        switch(e.type) {
        case SDL_QUIT: I_Quit(); break;
        case SDL_WINDOWEVENT:
            if (e.window.event==SDL_WINDOWEVENT_FOCUS_LOST) release_inputs();
            break;
        case SDL_KEYDOWN:
        case SDL_KEYUP:
            if (!e.key.repeat) postkey(translate(e.key.keysym.sym),e.type==SDL_KEYDOWN);
            break;
        case SDL_MOUSEBUTTONDOWN: case SDL_MOUSEBUTTONUP: {
            int bit=e.button.button==SDL_BUTTON_LEFT?1:e.button.button==SDL_BUTTON_RIGHT?2:e.button.button==SDL_BUTTON_MIDDLE?4:0;
            if (e.type==SDL_MOUSEBUTTONDOWN) mousebuttons|=bit; else mousebuttons&=~bit;
            postmouse(0,0); break;
        }
        case SDL_MOUSEMOTION:
            if (relative) { dx+=e.motion.xrel; dy+=e.motion.yrel; }
            break;
        }
    }
    if (dx||dy) postmouse(dx,dy);
}
void I_SetPalette(byte *p)
{
    int i,g=usegamma;
    if(g<0||g>4) g=0;
    for(i=0;i<256;i++) palette32[i]=0xff000000u|((uint32_t)gammatable[g][p[i*3]]<<16)|((uint32_t)gammatable[g][p[i*3+1]]<<8)|gammatable[g][p[i*3+2]];
}
void I_UpdateNoBlit(void) {}
void I_FinishUpdate(void)
{
    int i;
    if (!texture) return;
    for(i=0;i<SCREENWIDTH*SCREENHEIGHT;i++) pixels[i]=palette32[screens[0][i]];
    if(SDL_UpdateTexture(texture,NULL,pixels,SCREENWIDTH*sizeof(uint32_t))<0 ||
       SDL_RenderClear(renderer)<0 || SDL_RenderCopy(renderer,texture,NULL,NULL)<0)
        I_Error("SDL render: %s",SDL_GetError());
    SDL_RenderPresent(renderer);
    EL_RenderedFrames++;
}
void I_ReadScreen(byte *scr) { memcpy(scr,screens[0],SCREENWIDTH*SCREENHEIGHT); }
