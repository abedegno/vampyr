// SPDX-License-Identifier: MIT
import {WASI,WASIProcExit,File,Directory,PreopenDirectory,ConsoleStdout} from './vendor/wasi/index.js';
import * as Asyncify from './vendor/asyncify.mjs';
import {Graphics} from './graphics.js';

let queue=[],waiting=null,started=false,instance,graphics,inputMode='';
const send=(message,transfer=[])=>postMessage(message,transfer);
const pause=ms=>new Promise(resolve=>setTimeout(resolve,ms));
const decode=base64=>Uint8Array.from(atob(base64),ch=>ch.charCodeAt(0));
function input(mode){if(mode!==inputMode){inputMode=mode;send({type:'input',mode});}}

onmessage=async({data})=>{
  if(data.type==='keys'){
    queue.push(...data.bytes);
    if(waiting&&queue.length){const resolve=waiting;waiting=null;resolve(queue.shift());}
    return;
  }
  if(data.type!=='start'||started)return;
  started=true;
  try {
    const [assets,font,response]=await Promise.all([
      fetch('./assets.json').then(r=>{if(!r.ok)throw Error('Cannot load game assets');return r.json();}),
      fetch('./font.bin').then(r=>r.arrayBuffer()),fetch('./vampyr.wasm'),
    ]);
    if(!response.ok)throw Error('Cannot load the WebAssembly game');
    const originals=new Map(Object.entries(assets).map(([name,bytes])=>[name,new File(decode(bytes),{readonly:true})]));
    const saveDirectory=new Directory(new Map());
    if(data.save){if(data.save.length!==77)throw Error('PLAYER.SAV must be exactly 77 bytes');saveDirectory.contents.set('PLAYER.SAV',new File(data.save));}
    const root=new PreopenDirectory('/',new Map([['assets',new Directory(originals)],['saves',saveDirectory]]));
    const stdout=ConsoleStdout.lineBuffered(text=>send({type:'log',text}));
    const args=['/vampyr','--assets','/assets','--saves','/saves'];
    if(data.mute)args.push('--mute');
    const env=data.seed===undefined?[]:['VAMPYR_SEED='+data.seed];
    const wasi=new WASI(args,env,[stdout,stdout,stdout,root],{debug:false});
    let previous=data.save?new Uint8Array(data.save):null;
    function publishSave(){
      const file=saveDirectory.contents.get('PLAYER.SAV');
      if(!file||file.data.length!==77)return;
      if(previous&&previous.every((value,i)=>value===file.data[i]))return;
      previous=file.data.slice();send({type:'save',bytes:previous});
    }
    const close=wasi.wasiImport.fd_close;
    wasi.wasiImport.fd_close=fd=>{const result=close(fd);publishSave();return result;};
    graphics=new Graphics(new Uint8Array(font),()=>instance.exports.memory,send);
    const imports={...graphics.imports(),
      vp_delay:async ms=>{graphics.present();await pause(data.fast?0:ms);},
      vp_sound:frequency=>send({type:'sound',frequency}),
      vp_quit:()=>0,
      vp_keypressed:async()=>{input('polling');graphics.present();if(!queue.length)await pause(4);return queue.length?1:0;},
      vp_readkey:()=>{
        graphics.present(true);input('blocking');
        return queue.length?queue.shift():new Promise(resolve=>{waiting=resolve;});
      },
    };
    ({instance}=await Asyncify.instantiateStreaming(response,{vampyr:imports,wasi_snapshot_preview1:wasi.wasiImport}));
    wasi.initialize(instance);
    send({type:'ready'});
    try{await instance.exports._start();send({type:'exit',code:0});}
    catch(error){if(error instanceof WASIProcExit)send({type:'exit',code:error.code});else throw error;}
    graphics.present(true);publishSave();
  }catch(error){send({type:'error',message:error.stack||String(error)});}
};
