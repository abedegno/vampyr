// SPDX-License-Identifier: MIT
import {TouchControls} from './touch.js';
const $=selector=>document.querySelector(selector),canvas=$('#screen'),context=canvas.getContext('2d');
const storageKey='vampyr.player.v1';
let worker=null,audio=null,oscillator=null,gain=null,lastSave=null,currentHz=0;
export const game={text:[],frames:0,mode:'idle',error:null,save:null};
window.vampyr=game;
Object.defineProperty(game,'audio',{get:()=>audio?{state:audio.state,frequency:currentHz,gain:gain?.gain.value}:null});
const status=text=>{$('#status').textContent=text;};
const encode=bytes=>btoa(String.fromCharCode(...bytes));
const decode=base64=>Uint8Array.from(atob(base64),ch=>ch.charCodeAt(0));
try{const saved=localStorage.getItem(storageKey);if(saved){lastSave=decode(saved);if(lastSave.length!==77)throw Error('Saved data has the wrong size');}}
catch(error){lastSave=null;status('Browser save unavailable: '+error.message);}
function updateSave(bytes){
  lastSave=new Uint8Array(bytes);game.save=Array.from(lastSave);$('#export').disabled=false;
  try{localStorage.setItem(storageKey,encode(lastSave));status('Game saved in this browser.');}
  catch{status('Browser storage is unavailable. Export your save to keep it.');}
}
if(lastSave){game.save=Array.from(lastSave);$('#export').disabled=false;}
function frequency(hz){
  currentHz=hz;
  if(!audio)return;oscillator.frequency.setValueAtTime(Math.max(1,hz),audio.currentTime);
  gain.gain.setValueAtTime(hz&&$('#sound').checked ? 0.035 : 0,audio.currentTime);
}
async function start(options={}){
  if(worker)return;
  try{
    if(!options.mute){
      if(navigator.audioSession)navigator.audioSession.type='playback';
      audio??=new AudioContext();await audio.resume();
      if(!oscillator){oscillator=audio.createOscillator();oscillator.type='square';gain=audio.createGain();gain.gain.value=0;oscillator.connect(gain).connect(audio.destination);oscillator.start();}
    }
    game.mode='loading';game.input=null;game.error=null;game.text=[];$('#transcript').textContent='';
    touch.setEnabled(false);
    $('#start').disabled=true;$('#import').disabled=true;status('Loading the original game…');
    worker=new Worker('./worker.js',{type:'module'});
    worker.onmessage=({data})=>{
      if(data.type==='frame'){context.putImageData(new ImageData(data.pixels,640,200),0,0);game.frames++;}
      else if(data.type==='text'){
        game.text.push(data.text);if(game.text.length>2000)game.text.splice(0,1000);
        $('#transcript').textContent=game.text.slice(-100).join('\n');
      }else if(data.type==='ready'){game.mode='running';touch.setEnabled(true);status('Use C to create a character, or J to continue.');}
      else if(data.type==='input'){game.input=data.mode;}
      else if(data.type==='save')updateSave(data.bytes);
      else if(data.type==='sound')frequency(data.frequency);
      else if(data.type==='error')finish(data.message);
      else if(data.type==='exit')finish(data.code?'Game exited with code '+data.code:null);
      else if(data.type==='log')console.log(data.text);
    };
    worker.onerror=event=>finish(event.message);
    worker.postMessage({type:'start',save:lastSave,mute:options.mute??false,fast:options.fast??false,seed:options.seed});
    canvas.focus();
  }catch(error){finish(error.message);}
}
function finish(error){
  touch.setEnabled(false);
  frequency(0);worker?.terminate();worker=null;game.mode=error?'error':'stopped';game.error=error;
  $('#start').disabled=false;$('#start').textContent='Start game';$('#import').disabled=false;
  status(error?'Game stopped: '+error:'Game closed. Your saved progress is kept in this browser.');
}
function bytesForKey(event){
  const scans={ArrowRight:77,ArrowLeft:75,ArrowUp:72,ArrowDown:80,Home:71,End:79,PageUp:73,PageDown:81,Insert:82,Delete:83};
  if(scans[event.key])return[0,scans[event.key]];
  if(event.ctrlKey&&/^[a-z]$/i.test(event.key))return[event.key.toUpperCase().charCodeAt(0)-64];
  const special={Enter:13,Escape:27,Backspace:8,Tab:9};
  if(special[event.key])return[special[event.key]];
  if(event.key.length===1&&event.key.charCodeAt(0)<=255&&!event.metaKey&&!event.altKey)return[event.key.charCodeAt(0)];
  return[];
}
function sendBytes(bytes){
  if(!worker||game.mode!=='running'||!bytes.length)return false;
  worker.postMessage({type:'keys',bytes});return true;
}
const touch=new TouchControls($('#touch-controls'),{
  send:keys=>sendBytes(keys.flatMap(key=>bytesForKey({key:key.startsWith('Ctrl+')?key.slice(5):key,ctrlKey:key.startsWith('Ctrl+')}))),
  focusGame:()=>canvas.focus({preventScroll:true}),
});
canvas.addEventListener('keydown',event=>{if(sendBytes(bytesForKey(event)))event.preventDefault();});
$('#start').onclick=()=>start();
$('#sound').onchange=async()=>{
  try{
    if(audio&&$('#sound').checked){
      if(navigator.audioSession)navigator.audioSession.type='playback';
      if(audio.state!=='running')await audio.resume();
    }
    frequency(currentHz);
  }catch{status('Audio is paused. Turn Sound off and on to retry.');}
};
$('#export').onclick=()=>{
  if(!lastSave)return;const url=URL.createObjectURL(new Blob([lastSave],{type:'application/octet-stream'}));
  const link=document.createElement('a');link.href=url;link.download='PLAYER.SAV';link.click();setTimeout(()=>URL.revokeObjectURL(url),1000);
};
$('#import').onchange=async event=>{
  const file=event.target.files[0];if(!file)return;
  if(file.size!==77){status('PLAYER.SAV must be exactly 77 bytes. The existing save was kept.');event.target.value='';return;}
  updateSave(new Uint8Array(await file.arrayBuffer()));status('Save imported. Start the game and choose J to continue.');event.target.value='';
};
// Test automation uses the same worker and browser events as normal play.
game.start=start;
