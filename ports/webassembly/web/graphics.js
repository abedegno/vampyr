// SPDX-License-Identifier: MIT
// Indexed BGI subset used by Vampyr. Font bytes are extracted from SDL_bgi.
export class Graphics {
  constructor(font,memory,send) {
    this.font=font;this.memory=memory;this.send=send;
    this.pages=Array.from({length:4},()=>new Uint8Array(640*200));
    this.active=0;this.visual=0;this.color=15;this.fill=0;this.x=0;this.y=0;
    this.palette=[0,1,2,3,4,5,6,7,16,17,18,19,20,21,22,23];
    this.dirty=true;this.last=0;this.scale=1;
  }
  pixel(x,y,color) {
    if(x>=0&&x<640&&y>=0&&y<200){this.pages[this.active][y*640+x]=color&15;this.dirty=true;}
  }
  get(x,y){return x>=0&&x<640&&y>=0&&y<200?this.pages[this.active][y*640+x]:0;}
  line(x,y,x2,y2) {
    const dx=Math.abs(x2-x),dy=-Math.abs(y2-y),sx=x<x2?1:-1,sy=y<y2?1:-1;
    let error=dx+dy;
    for(;;){this.pixel(x,y,this.color);if(x===x2&&y===y2)break;
      const twice=2*error;if(twice>=dy){error+=dy;x+=sx;}if(twice<=dx){error+=dx;y+=sy;}}
  }
  rectangle(x,y,x2,y2){this.line(x,y,x2,y);this.line(x2,y,x2,y2);this.line(x2,y2,x,y2);this.line(x,y2,x,y);}
  flood(x,y,border) {
    if(x<0||x>=640||y<0||y>=200||this.get(x,y)===border)return;
    const seen=new Uint8Array(640*200),pending=[y*640+x],page=this.pages[this.active];
    while(pending.length){const at=pending.pop();if(seen[at]||page[at]===border)continue;
      seen[at]=1;page[at]=this.fill;
      if(at%640)pending.push(at-1);if(at%640<639)pending.push(at+1);
      if(at>=640)pending.push(at-640);if(at<640*199)pending.push(at+640);}
    this.dirty=true;
  }
  string(pointer) {
    const bytes=new Uint8Array(this.memory().buffer);let result=[];
    for(let i=pointer;bytes[i];i++)result.push(bytes[i]);return result;
  }
  text(x,y,pointer) {
    const chars=this.string(pointer);this.x=x;this.y=y;
    for(const ch of chars){for(let row=0;row<8;row++)for(let col=0;col<8;col++)
      if(this.font[ch*8+row]&(128>>col))for(let j=0;j<this.scale;j++)for(let i=0;i<this.scale;i++)
        this.pixel(this.x+col*this.scale+i,this.y+row*this.scale+j,this.color);
      this.x+=8*this.scale;}
    if(chars.length)this.send({type:'text',text:String.fromCharCode(...chars)});
  }
  imageSize(x,y,x2,y2){return 4+(x2-x+1)*(y2-y+1);}
  getImage(x,y,x2,y2,pointer) {
    const width=x2-x+1,height=y2-y+1,view=new DataView(this.memory().buffer);
    view.setUint16(pointer,width,true);view.setUint16(pointer+2,height,true);
    const bytes=new Uint8Array(this.memory().buffer,pointer+4,width*height);
    for(let j=0;j<height;j++)for(let i=0;i<width;i++)bytes[j*width+i]=this.get(x+i,y+j);
  }
  putImage(x,y,pointer,op) {
    const view=new DataView(this.memory().buffer),width=view.getUint16(pointer,true),height=view.getUint16(pointer+2,true);
    const bytes=new Uint8Array(this.memory().buffer,pointer+4,width*height);
    for(let j=0;j<height;j++)for(let i=0;i<width;i++){
      const a=bytes[j*width+i],b=this.get(x+i,y+j);
      this.pixel(x+i,y+j,[a,a^b,a|b,a&b,~a][op]);}
  }
  present(force=false) {
    const now=performance.now();if(!this.dirty||(!force&&now-this.last<16))return;
    const pixels=new Uint8ClampedArray(640*200*4),page=this.pages[this.visual];
    for(let i=0;i<page.length;i++){
      const n=this.palette[page[i]],at=i*4;
      // EGALo's 200-line RGBI monitor wiring: bit 4 brightens all channels.
      // Bits 3 and 5 only provide separate intensities in 350-line modes.
      const intensity=((n>>4)&1)*85;
      pixels[at]=((n>>2)&1)*170+intensity;
      pixels[at+1]=(n&0x17)===6?85:((n>>1)&1)*170+intensity;
      pixels[at+2]=(n&1)*170+intensity;pixels[at+3]=255;}
    this.send({type:'frame',pixels},[pixels.buffer]);this.dirty=false;this.last=now;
  }
  imports() {
    return {
      vp_init:()=>{},vp_close:()=>this.present(true),
      cleardevice:()=>{this.pages[this.active].fill(0);this.x=0;this.y=0;this.dirty=true;},
      vp_setvisual:p=>{this.visual=p;this.dirty=true;this.present(true);},
      vp_setpalette:(entry,color)=>{this.palette[entry]=color;this.dirty=true;this.present();},
      imagesize:(...args)=>this.imageSize(...args),getimage:(...args)=>this.getImage(...args),putimage:(...args)=>this.putImage(...args),
      outtextxy:(...args)=>this.text(...args),outtext:p=>this.text(this.x,this.y,p),
      getpixel:(x,y)=>this.get(x,y),setcolor:c=>{this.color=c;},setactivepage:p=>{this.active=p;},
      settextstyle:(font,direction,size)=>{if(font!==0||direction!==0)throw Error('Unsupported BGI font style');this.scale=size||1;},
      setfillstyle:(pattern,color)=>{if(pattern!==1)throw Error('Unsupported BGI fill style');this.fill=color;},
      putpixel:(...args)=>this.pixel(...args),line:(...args)=>this.line(...args),rectangle:(...args)=>this.rectangle(...args),
      floodfill:(...args)=>this.flood(...args),moveto:(x,y)=>{this.x=x;this.y=y;},
    };
  }
}
