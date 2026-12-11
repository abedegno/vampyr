/* SPDX-License-Identifier: MIT
 * Vampyr's Pascal/SDL adapter. SDL_bgi drawing/font source remains unchanged.
 * Its ARGB pixels carry unique logical EGA indices; only presentation applies
 * the palette. In particular, a fade to black must not destroy color identity.
 */
#include "SDL2_bgi.h"
#include <ctype.h>
#include <errno.h>
#include <limits.h>

#define WIDTH 640
#define HEIGHT 200
static int initialized, visual_page, closing, keys[512], qread, qwrite;
static Uint32 logical_pixels[WIDTH*HEIGHT], display_pixels[WIDTH*HEIGHT];
static Uint32 palette[16], last_present, next_poll;
static SDL_Texture *screen_texture;
static SDL_AudioDeviceID speaker;
static SDL_atomic_t frequency;
static double phase;
static int fast;
typedef struct { char mode; unsigned char bytes[1024]; int count, pos; char path[1024]; } Replay;
static Replay replay[2048];
static int replay_count, replay_pos;

static Uint32 ega_color(int n) {
  /* EGALo (640x200): bit 4 is shared intensity; bits 3 and 5 are
     ignored. The 350-line 64-colour interpretation is different. */
  unsigned intensity=((n>>4)&1)*85;
  unsigned r=((n>>2)&1)*170+intensity;
  unsigned g=((n>>1)&1)*170+intensity;
  unsigned b=(n&1)*170+intensity;
  if((n&0x17)==6)g=85; /* RGBI monitor's dark-yellow to brown correction. */
  return 0xff000000u|(r<<16)|(g<<8)|b;
}
static void audio_samples(void *unused, Uint8 *stream, int length) {
  Sint16 *samples=(Sint16*)stream;
  int hz=SDL_AtomicGet(&frequency);
  (void)unused;
  for (int i=0;i<length/2;i++) {
    samples[i]=hz ? (phase<0.5 ? 1600 : -1600) : 0;
    phase+=(double)hz/48000.0;
    if (phase>=1.0) phase-=floor(phase);
  }
}
static void queue(int value) {
  int next=(qwrite+1)%512;
  if (next!=qread) {keys[qwrite]=value;qwrite=next;}
}
static void translate_key(SDL_Keycode key, SDL_Keymod mod) {
  int scan=0;
  switch(key) {
    case SDLK_UP:scan=72;break; case SDLK_DOWN:scan=80;break;
    case SDLK_LEFT:scan=75;break; case SDLK_RIGHT:scan=77;break;
    case SDLK_HOME:scan=71;break;case SDLK_END:scan=79;break;
    case SDLK_PAGEUP:scan=73;break;case SDLK_PAGEDOWN:scan=81;break;
    case SDLK_INSERT:scan=82;break;case SDLK_DELETE:scan=83;break;
    default:break;
  }
  if(scan){queue(0);queue(scan);return;}
  switch(key) {
    case SDLK_KP_ENTER:key=SDLK_RETURN;break;
    case SDLK_KP_PLUS:key='+';break;case SDLK_KP_MINUS:key='-';break;
    case SDLK_KP_MULTIPLY:key='*';break;case SDLK_KP_DIVIDE:key='/';break;
    case SDLK_KP_EQUALS:key='=';break;case SDLK_KP_PERIOD:key='.';break;
    case SDLK_KP_0:key='0';break;case SDLK_KP_1:key='1';break;
    case SDLK_KP_2:key='2';break;case SDLK_KP_3:key='3';break;
    case SDLK_KP_4:key='4';break;case SDLK_KP_5:key='5';break;
    case SDLK_KP_6:key='6';break;case SDLK_KP_7:key='7';break;
    case SDLK_KP_8:key='8';break;case SDLK_KP_9:key='9';break;
    default:break;
  }
  if(key<0 || key>127)return;
  if((mod&KMOD_CTRL) && key>='a' && key<='z')key=key-'a'+1;
  else if(key>='a'&&key<='z') {
    if (!!(mod&KMOD_SHIFT) ^ !!(mod&KMOD_CAPS))key=toupper(key);
  } else if(mod&KMOD_SHIFT) {
    const char *plain="1234567890-=[]\\;',./`";
    const char *shift="!@#$%^&*()_+{}|:\"<>?~";
    const char *at=strchr(plain,(char)key);
    if(at)key=shift[at-plain];
  }
  queue(key);
}
static void load_replay(void) {
  const char *name=getenv("VAMPYR_REPLAY");char line[2048];
  if(!name || !*name)return;
  FILE *file=fopen(name,"r");
  if(!file){fprintf(stderr,"Cannot open replay: %s\n",name);exit(2);}
  while(fgets(line,sizeof(line),file)) {
    if(line[0]=='#'||isspace((unsigned char)line[0]))continue;
    if(replay_count>=2048){fprintf(stderr,"Replay too long\n");exit(2);}
    Replay *r=&replay[replay_count];r->mode=line[0];
    if(r->mode=='W'){r->count=atoi(line+1);if(r->count<1||r->count>10000){fprintf(stderr,"Invalid replay wait\n");exit(2);}}
    else if(r->mode=='S') {
      char *p=line+1;while(isspace((unsigned char)*p))p++;
      p[strcspn(p,"\r\n")]=0;SDL_snprintf(r->path,sizeof(r->path),"%s",p);
    } else if(r->mode=='R'||r->mode=='P') {
      char *p=line+1,*end;
      while(1){unsigned long n=strtoul(p,&end,16);if(end==p)break;
        if(n>255||r->count>=1024){fprintf(stderr,"Invalid replay byte\n");exit(2);}
        r->bytes[r->count++]=(unsigned char)n;p=end;}
      if(!r->count){fprintf(stderr,"Empty replay line\n");exit(2);}
    }else{fprintf(stderr,"Invalid replay mode\n");exit(2);}
    replay_count++;
  }
  fclose(file);
}
void vp_present(void) {
  if(!initialized)return;
  int page=getactivepage();setactivepage(visual_page);getbuffer(logical_pixels);setactivepage(page);
  for(int i=0;i<WIDTH*HEIGHT;i++)display_pixels[i]=palette[logical_pixels[i]&15];
  SDL_UpdateTexture(screen_texture,NULL,display_pixels,WIDTH*4);
  SDL_SetRenderDrawColor(bgi_renderer,0,0,0,255);SDL_RenderClear(bgi_renderer);
  SDL_RenderCopy(bgi_renderer,screen_texture,NULL,NULL);SDL_RenderPresent(bgi_renderer);
  last_present=SDL_GetTicks();
}
int vp_screenshot(const char *path) {
  vp_present();
  SDL_Surface *s=SDL_CreateRGBSurfaceWithFormatFrom(display_pixels,WIDTH,HEIGHT,32,WIDTH*4,SDL_PIXELFORMAT_ARGB8888);
  if(!s)return -1;
  int result=SDL_SaveBMP(s,path);SDL_FreeSurface(s);return result;
}
static void pump(void) {
  SDL_Event event;
  while(SDL_PollEvent(&event)) {
    if(event.type==SDL_QUIT || (event.type==SDL_WINDOWEVENT&&event.window.event==SDL_WINDOWEVENT_CLOSE))closing=1;
    if(event.type==SDL_KEYDOWN)translate_key(event.key.keysym.sym,(SDL_Keymod)event.key.keysym.mod);
  }
  while(replay_pos<replay_count && (replay[replay_pos].mode=='S'||replay[replay_pos].mode=='W')) {
    Replay *r=&replay[replay_pos];
    if(r->mode=='W')next_poll=SDL_GetTicks()+(Uint32)r->count;
    else if(vp_screenshot(r->path)){fprintf(stderr,"Screenshot failed\n");exit(2);}
    replay_pos++;
  }
  if(SDL_GetTicks()-last_present>=16)vp_present();
}
void vp_init(void) {
  if(initialized)return;
  SDL_SetMainReady();
  setwinoptions("Vampyr - The Talisman of Invocation",SDL_WINDOWPOS_CENTERED,SDL_WINDOWPOS_CENTERED,SDL_WINDOW_RESIZABLE|SDL_WINDOW_ALLOW_HIGHDPI);
  initwindow(WIDTH,HEIGHT);sdlbgifast();
  initialized=1;visual_page=0;closing=0;
  SDL_SetHint(SDL_HINT_RENDER_SCALE_QUALITY,"nearest");
  SDL_RenderSetLogicalSize(bgi_renderer,640,400);
  SDL_SetWindowSize(bgi_window,1280,800);
  screen_texture=SDL_CreateTexture(bgi_renderer,SDL_PIXELFORMAT_ARGB8888,SDL_TEXTUREACCESS_STREAMING,WIDTH,HEIGHT);
  if(!screen_texture){fprintf(stderr,"SDL texture: %s\n",SDL_GetError());exit(1);}
  const int initial[16]={0,1,2,3,4,5,6,7,16,17,18,19,20,21,22,23};
  struct palettetype markers={0};markers.size=16;
  for(int i=0;i<16;i++){markers.colors[i]=0xff000000u|i;palette[i]=ega_color(initial[i]);}
  setallpalette(&markers);
  setcolor(15);setbkcolor(0);cleardevice();
  fast=getenv("VAMPYR_FAST") && strcmp(getenv("VAMPYR_FAST"),"0")!=0;
  SDL_AudioSpec wanted={0},got={0};
  wanted.freq=48000;wanted.format=AUDIO_S16SYS;wanted.channels=1;wanted.samples=1024;wanted.callback=audio_samples;
  if(SDL_InitSubSystem(SDL_INIT_AUDIO)==0){speaker=SDL_OpenAudioDevice(NULL,0,&wanted,&got,0);if(speaker)SDL_PauseAudioDevice(speaker,0);}
  load_replay();vp_present();
}
void vp_close(void) {
  if(!initialized)return;
  SDL_AtomicSet(&frequency,0);
  if(speaker){SDL_CloseAudioDevice(speaker);speaker=0;}
  SDL_DestroyTexture(screen_texture);screen_texture=NULL;closegraph();initialized=0;
}
void vp_setvisual(int page){if(page>=0&&page<4){visual_page=page;vp_present();}}
void vp_setpalette(int entry,int color){if(entry>=0&&entry<16&&color>=0&&color<64)palette[entry]=ega_color(color);}
int vp_quit(void){return closing;}
int vp_keypressed(void) {
  if(!initialized)return 0;
  pump();
  if(qread!=qwrite)return 1;
  if(replay_pos<replay_count && replay[replay_pos].mode=='P' && (Sint32)(SDL_GetTicks()-next_poll)>=0)return 1;
  SDL_Delay(1);return 0;
}
int vp_readkey(void) {
  for(;;){
    pump();if(closing){fprintf(stderr,"Window closed\n");return -1;}
    if(qread!=qwrite){int n=keys[qread];qread=(qread+1)%512;return n;}
    if(replay_pos<replay_count){Replay *r=&replay[replay_pos];
      if(r->mode=='R'||(r->mode=='P'&&(Sint32)(SDL_GetTicks()-next_poll)>=0)){
        int n=r->bytes[r->pos++];if(getenv("VAMPYR_TRACE"))fprintf(stderr,"replay: %c %02X\n",r->mode,n);if(r->pos==r->count){replay_pos++;next_poll=SDL_GetTicks()+100;}return n;
      }
    }else if(getenv("VAMPYR_REPLAY")){fprintf(stderr,"Replay exhausted while waiting for input\n");return -2;}
    SDL_Delay(2);
  }
}
void vp_delay(unsigned ms) {
  if(!initialized){SDL_Delay(ms);return;}
  Uint32 until=SDL_GetTicks()+(fast?0:ms);
  do{pump();if(closing)return;if(!fast)SDL_Delay(1);}while((Sint32)(until-SDL_GetTicks())>0);
}
void vp_sound(int hz){SDL_AtomicSet(&frequency,hz>0?hz:0);}
int vp_frequency(void){return SDL_AtomicGet(&frequency);}
int vp_audio_available(void){return speaker!=0;}
void vp_test_key(int key,int mod){SDL_Event e={0};e.type=SDL_KEYDOWN;e.key.keysym.sym=key;e.key.keysym.mod=mod;SDL_PushEvent(&e);}
Uint32 vp_displaypixel(int x,int y){vp_present();return display_pixels[y*WIDTH+x];}
void vp_test_audio(Sint16 *samples,int count){
  if(speaker)SDL_LockAudioDevice(speaker);
  audio_samples(NULL,(Uint8*)samples,count*2);
  if(speaker)SDL_UnlockAudioDevice(speaker);
}
