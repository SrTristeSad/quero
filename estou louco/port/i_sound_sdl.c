/* SDL2 PCM mixer for Doom WAD sound effects. GPL-2.0. */
#define SDL_MAIN_HANDLED
#include <SDL.h>
#include <stdint.h>
#include <stdlib.h>
#include <stdio.h>
#include <string.h>
#include "doomdef.h"
#include "i_sound.h"
#include "w_wad.h"
#include "z_zone.h"
#include "m_argv.h"
#define CHANNELS 16
typedef struct {
    unsigned char *data;
    int length, rate, vol, sep, pitch, handle, live;
    double pos;
} channel_t;
static channel_t channels[CHANNELS];
static SDL_AudioDeviceID device;
static int next_handle=1;
static int clamp(int v,int lo,int hi) { return v<lo?lo:v>hi?hi:v; }
static void mix(void *unused,Uint8 *stream,int len) {
    Sint16 *out=(Sint16*)stream; int i,j;
    (void)unused;
    memset(stream,0,len);
    for(i=0;i<len/4;i++) {
        int l=0,r=0;
        for(j=0;j<CHANNELS;j++) {
            channel_t *c=&channels[j]; int s;
            if(!c->live) continue;
            if(c->pos>=c->length) { c->live=0; continue; }
            s=((int)c->data[(int)c->pos]-128)*c->vol*16;
            l+=s*(255-c->sep)/255; r+=s*c->sep/255;
            c->pos+=(double)c->rate/44100.0*(double)c->pitch/128.0;
        }
        out[i*2]=(Sint16)clamp(l,-32768,32767);
        out[i*2+1]=(Sint16)clamp(r,-32768,32767);
    }
}
void I_InitSound(void) {
    SDL_AudioSpec want;
    if(M_CheckParm("-nosound")||M_CheckParm("-nosfx")) return;
    if(SDL_InitSubSystem(SDL_INIT_AUDIO)<0) { fprintf(stderr,"Audio unavailable: %s\n",SDL_GetError()); return; }
    SDL_zero(want); want.freq=44100; want.format=AUDIO_S16SYS;
    want.channels=2; want.samples=1024; want.callback=mix;
    device=SDL_OpenAudioDevice(NULL,0,&want,NULL,0);
    if(device) SDL_PauseAudioDevice(device,0);
    else fprintf(stderr,"Audio unavailable: %s\n",SDL_GetError());
}
void I_ShutdownSound(void) {
    int i; if(device) SDL_CloseAudioDevice(device); device=0;
    for(i=0;i<CHANNELS;i++) {free(channels[i].data); channels[i].data=NULL; channels[i].live=0;}
    SDL_QuitSubSystem(SDL_INIT_AUDIO);
}
void I_UpdateSound(void) {}
void I_SubmitSound(void) {}
void I_SetChannels(void) {}
int I_GetSfxLumpNum(sfxinfo_t *s) {
    char name[9]; if(s->link) s=s->link;
    snprintf(name,sizeof(name),"ds%.6s",s->name);
    return W_CheckNumForName(name);
}
int I_StartSound(int id,int vol,int sep,int pitch,int priority) {
    int lump,len,rate,n,i,slot=-1,handle;
    unsigned char *raw,*copy;
    unsigned long declared;
    (void)priority;
    if(!device || id<=0 || id>=NUMSFX) return 0;
    lump=I_GetSfxLumpNum(&S_sfx[id]); if(lump<0) return 0;
    len=W_LumpLength(lump); if(len<8) return 0;
    raw=W_CacheLumpNum(lump,PU_CACHE);
    if(raw[0]!=3||raw[1]!=0) return 0;
    rate=raw[2]|(raw[3]<<8); if(!rate) return 0;
    declared=(unsigned long)raw[4]|((unsigned long)raw[5]<<8)|((unsigned long)raw[6]<<16)|((unsigned long)raw[7]<<24);
    n=len-8; if(declared<(unsigned long)n) n=(int)declared; if(n<=0) return 0;
    copy=malloc(n); if(!copy) return 0; memcpy(copy,raw+8,n);
    SDL_LockAudioDevice(device);
    for(i=0;i<CHANNELS;i++) if(!channels[i].live) {slot=i;break;}
    if(slot<0) slot=0;
    free(channels[slot].data);
    channels[slot].data=copy; channels[slot].length=n; channels[slot].rate=rate;
    channels[slot].vol=clamp(vol,0,127); channels[slot].sep=clamp(sep,0,255); channels[slot].pitch=clamp(pitch,1,255);
    channels[slot].pos=0; handle=next_handle; if(++next_handle>1000000000) next_handle=1;
    channels[slot].handle=handle; channels[slot].live=1;
    SDL_UnlockAudioDevice(device); return handle;
}
void I_StopSound(int handle) {
    int i; if(!device||!handle) return; SDL_LockAudioDevice(device);
    for(i=0;i<CHANNELS;i++) if(channels[i].handle==handle) channels[i].live=0;
    SDL_UnlockAudioDevice(device);
}
int I_SoundIsPlaying(int handle) {
    int i,result=0; if(!device||!handle) return 0; SDL_LockAudioDevice(device);
    for(i=0;i<CHANNELS;i++) if(channels[i].handle==handle&&channels[i].live) result=1;
    SDL_UnlockAudioDevice(device); return result;
}
void I_UpdateSoundParams(int handle,int vol,int sep,int pitch) {
    int i; if(!device||!handle) return; SDL_LockAudioDevice(device);
    for(i=0;i<CHANNELS;i++) if(channels[i].handle==handle&&channels[i].live) {
        channels[i].vol=clamp(vol,0,127); channels[i].sep=clamp(sep,0,255); channels[i].pitch=clamp(pitch,1,255);
    }
    SDL_UnlockAudioDevice(device);
}
/* MUS/MIDI support is intentionally deferred. */
void I_InitMusic(void) {}
void I_ShutdownMusic(void) {}
void I_SetMusicVolume(int volume) {(void)volume;}
void I_PauseSong(int handle) {(void)handle;}
void I_ResumeSong(int handle) {(void)handle;}
int I_RegisterSong(void *data) {(void)data;return 1;}
void I_PlaySong(int handle,int looping) {(void)handle;(void)looping;}
void I_StopSong(int handle) {(void)handle;}
void I_UnRegisterSong(int handle) {(void)handle;}
