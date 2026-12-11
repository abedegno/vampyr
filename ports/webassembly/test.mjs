// SPDX-License-Identifier: MIT
import assert from 'node:assert/strict';
import fs from 'node:fs';
import http from 'node:http';
import path from 'node:path';
import os from 'node:os';
import {spawnSync} from 'node:child_process';
import {fileURLToPath} from 'node:url';
import puppeteer from 'puppeteer-core';
import {Graphics} from './web/graphics.js';

const root=fileURLToPath(new URL('../../',import.meta.url));
const site=path.join(root,'build/webassembly/site'),out=path.join(root,'build/webassembly');
fs.writeFileSync(path.join(out,'verification.json'),JSON.stringify({status:'running'})+'\n');
// These expected colors and XOR semantics match the native adapter contracts.
const memory=new WebAssembly.Memory({initial:1});let frame;
const graphics=new Graphics(new Uint8Array(fs.readFileSync(path.join(site,'font.bin'))),()=>memory,message=>{if(message.type==='frame')frame=message.pixels;});
graphics.pixel(1,1,3);graphics.present(true);
const oracle=fs.readFileSync(path.join(root,'ports/freepascal/tests/ega200-palette.csv'),'utf8').trim().split(/\r?\n/).slice(2).map(line=>line.split(',').map(Number));
assert.equal(oracle.length,64);
for(const [input,attribute,r,g,b]of oracle){
  assert.equal(attribute,input);graphics.palette[3]=input;graphics.dirty=true;graphics.present(true);
  assert.deepEqual([...frame.slice((640+1)*4,(640+1)*4+4)],[r*255/63,g*255/63,b*255/63,255],`Turbo Pascal EGALo palette ${input}`);
}
graphics.palette[3]=3;graphics.dirty=true;graphics.present(true);
assert.deepEqual([...frame.slice((640+1)*4,(640+1)*4+4)],[0,170,170,255]);
graphics.palette.fill(0);graphics.dirty=true;graphics.present(true);
assert.deepEqual([...frame.slice((640+1)*4,(640+1)*4+4)],[0,0,0,255]);
graphics.palette[3]=3;graphics.dirty=true;graphics.present(true);
assert.deepEqual([...frame.slice((640+1)*4,(640+1)*4+4)],[0,170,170,255]);
graphics.getImage(1,1,1,1,0);graphics.putImage(1,1,0,1);assert.equal(graphics.get(1,1),0);
graphics.putImage(1,1,0,1);assert.equal(graphics.get(1,1),3);
const capacity=graphics.imageSize(0,0,23,79);new Uint8Array(memory.buffer).fill(165);
graphics.getImage(0,0,22,79,0);
assert.ok(new Uint8Array(memory.buffer,capacity,16).every(value=>value===165));
console.log('PASS: all 64 palette inputs match the Turbo Pascal EGALo oracle; restoration, XOR and image capacity');
const mime={'.html':'text/html','.js':'text/javascript','.mjs':'text/javascript','.wasm':'application/wasm','.json':'application/json','.css':'text/css'};
const server=http.createServer((req,res)=>{
  const filename=path.resolve(site,'.'+decodeURIComponent(req.url.split('?')[0]==='/'?'/index.html':req.url.split('?')[0]));
  if(!filename.startsWith(site+path.sep)||!fs.existsSync(filename)){res.writeHead(404);res.end();return;}
  res.writeHead(200,{'Content-Type':mime[path.extname(filename)]||'application/octet-stream'});fs.createReadStream(filename).pipe(res);
}).listen(0,'127.0.0.1');
await new Promise(resolve=>server.on('listening',resolve));
let chrome=process.env.BROWSER_EXECUTABLE;
for(const command of ['google-chrome','chromium','chromium-browser']){
  if(!chrome){const result=spawnSync('which',[command],{encoding:'utf8'});if(result.status===0)chrome=result.stdout.trim();}
}
if(!chrome&&process.platform==='darwin'){
  const installed='/Applications/Google Chrome.app/Contents/MacOS/Google Chrome';
  if(fs.existsSync(installed))chrome=installed;
  const cache=path.join(os.homedir(),'Library/Caches/ms-playwright');
  const entries=fs.existsSync(cache)?fs.readdirSync(cache).filter(name=>/^chromium-\d+$/.test(name)).sort((a,b)=>Number(b.split('-')[1])-Number(a.split('-')[1])):[];
  if(!chrome)for(const entry of entries){
    const candidate=path.join(cache,entry,'chrome-mac-arm64/Google Chrome for Testing.app/Contents/MacOS/Google Chrome for Testing');
    if(fs.existsSync(candidate)){chrome=candidate;break;}
  }
}
if(!chrome)throw Error('Set BROWSER_EXECUTABLE to a Chromium/Chrome executable');
const browser=await puppeteer.launch({executablePath:chrome,headless:true,args:['--no-sandbox']});
let page;
try {
  page=await browser.newPage();await page.setViewport({width:1280,height:1050});
  const logs=[];page.on('console',message=>logs.push(message.text()));page.on('pageerror',error=>logs.push(String(error)));
  await page.goto(`http://127.0.0.1:${server.address().port}/`);
  await page.evaluate(()=>window.vampyr.start({fast:true,mute:true,seed:123}));
  await page.waitForFunction(()=>window.vampyr.mode==='error'||window.vampyr.input==='blocking',{timeout:30000});
  const state=await page.evaluate(()=>({mode:vampyr.mode,error:vampyr.error,text:vampyr.text.slice(-30),frames:vampyr.frames}));
  fs.writeFileSync(path.join(out,'browser-smoke.json'),JSON.stringify({state,logs},null,2));
  await page.screenshot({path:path.join(out,'browser-title.png')});
  assert.notEqual(state.mode,'error',state.error);assert.ok(state.frames>0);
  const titleColors=await page.evaluate(()=>{
    const bytes=document.querySelector('canvas').getContext('2d').getImageData(0,0,640,200).data;
    const colors=new Set();for(let i=0;i<bytes.length;i+=4)colors.add((bytes[i]<<16)|(bytes[i+1]<<8)|bytes[i+2]);return[...colors];
  });
  const rgbi=[0x000000,0x0000aa,0x00aa00,0x00aaaa,0xaa0000,0xaa00aa,0xaa5500,0xaaaaaa,0x555555,0x5555ff,0x55ff55,0x55ffff,0xff5555,0xff55ff,0xffff55,0xffffff];
  assert.ok(titleColors.length>=8);
  for(const color of titleColors)assert.ok(rgbi.includes(color),'title contains a colour unavailable in EGALo: '+color.toString(16));
  console.log('PASS: Pascal WebAssembly loaded original assets and reached its title menu');
  async function healthy(){assert.equal(await page.evaluate(()=>vampyr.error),null);}
  async function text(value){
    await page.waitForFunction(value=>vampyr.error||vampyr.text.some(line=>line.includes(value)),{timeout:15000},value);await healthy();
  }
  async function mode(value){await page.waitForFunction(value=>vampyr.error||vampyr.mode===value,{timeout:15000},value);await healthy();}
  await page.keyboard.press('c');await text('Enter name');
  await page.keyboard.type('WEBTEST');await page.keyboard.press('Enter');await text('Race :');
  await page.keyboard.press('h');await text('Physical Strength');await page.keyboard.press('Space');
  await text('Keep player');await page.keyboard.press('y');await text('Skill point(s)');
  await page.keyboard.type('+'.repeat(99));await page.keyboard.press('Enter');
  await page.keyboard.type('+'.repeat(81));await page.keyboard.press('Enter');
  await page.waitForFunction(()=>vampyr.error||vampyr.save?.length===77,{timeout:15000});await healthy();
  let save=await page.evaluate(()=>vampyr.save);
  assert.deepEqual(save.slice(0,11),[10,...Buffer.from('WEBTEST   ')]);
  await page.keyboard.press('j');
  await page.waitForFunction(()=>vampyr.error||vampyr.input==='polling',{timeout:15000});await healthy();
  await page.screenshot({path:path.join(out,'browser-world.png')});
  await page.keyboard.press('ArrowRight');await page.keyboard.press('s');await text('Save the game?');await page.keyboard.press('y');
  await page.waitForFunction(()=>vampyr.error||vampyr.save?.[61]===43,{timeout:15000});await healthy();
  save=await page.evaluate(()=>vampyr.save);assert.deepEqual(save.slice(61,63),[43,42]);
  await page.keyboard.press('q');await text('Are you sure?');await page.keyboard.press('y');await mode('stopped');
  console.log('PASS: real browser keyboard, character creation, skills, movement, save and quit');
  await page.reload();assert.deepEqual(await page.evaluate(()=>vampyr.save),save);
  await page.evaluate(()=>vampyr.start({fast:true,mute:true,seed:123}));await text('[J]ourney Onward');
  await page.keyboard.press('j');await page.waitForFunction(()=>vampyr.error||vampyr.input==='polling',{timeout:15000});await healthy();
  await page.keyboard.press('ArrowLeft');await page.keyboard.press('s');await text('Save the game?');await page.keyboard.press('y');
  await page.waitForFunction(()=>vampyr.error||vampyr.save?.[61]===42,{timeout:15000});await healthy();
  save=await page.evaluate(()=>vampyr.save);assert.deepEqual(save.slice(61,63),[42,42]);
  await page.keyboard.press('q');await text('Are you sure?');await page.keyboard.press('y');await mode('stopped');
  console.log('PASS: browser refresh persisted the save; the game resumed and moved from saved coordinates');
  const downloads=fs.mkdtempSync(path.join(out,'downloads-'));
  const session=await page.createCDPSession();
  await session.send('Browser.setDownloadBehavior',{behavior:'allow',downloadPath:downloads});
  await page.click('#export');
  const exported=path.join(downloads,'PLAYER.SAV');
  for(let i=0;i<50&&!fs.existsSync(exported);i++)await new Promise(resolve=>setTimeout(resolve,100));
  assert.deepEqual([...fs.readFileSync(exported)],save);
  const input=await page.$('#import'),bad=path.join(downloads,'bad.sav');fs.writeFileSync(bad,'bad');
  await input.uploadFile(bad);
  await page.waitForFunction(()=>document.querySelector('#status').textContent.includes('exactly 77 bytes'));
  assert.deepEqual(await page.evaluate(()=>vampyr.save),save);
  const imported=Buffer.from(save);Buffer.from('DOSIMPORT ').copy(imported,1);imported[12]=7;
  const fixture=path.join(downloads,'import.sav');fs.writeFileSync(fixture,imported);await input.uploadFile(fixture);
  await page.waitForFunction(()=>vampyr.save?.[12]===7);assert.deepEqual(await page.evaluate(()=>vampyr.save),[...imported]);
  await page.evaluate(()=>vampyr.start({fast:true,mute:true,seed:123}));await text('[J]ourney Onward');
  await page.keyboard.press('j');await text('DOSIMPORT');
  await page.keyboard.press('q');await text('Are you sure?');await page.keyboard.press('y');await mode('stopped');
  console.log('PASS: exact 77-byte save download/import, imported player loaded, truncated import preserved the existing save');
  await page.click('#start');
  await page.waitForFunction(()=>vampyr.error||(vampyr.audio?.state==='running'&&vampyr.audio.frequency>0&&vampyr.audio.gain>0),{timeout:20000});await healthy();
  await page.click('#sound');await page.waitForFunction(()=>!document.querySelector('#sound').checked&&vampyr.audio.gain===0,{timeout:10000});
  await page.click('#sound');await page.waitForFunction(()=>vampyr.audio.frequency>0&&vampyr.audio.gain>0,{timeout:10000});
  console.log('PASS: user-gesture audio startup and live mute/unmute during original speaker music');
  const report={status:'passed',engine:await browser.version(),checks:['EGA palette, XOR and image capacity','Pascal Wasm title and original assets','character creation and skill allocation','keyboard movement and exact save coordinates','save persistence across page refresh','77-byte save export and import','bad-size save rejection','browser speaker audio and live mute'],crossOriginIsolated:await page.evaluate(()=>crossOriginIsolated)};
  assert.equal(report.crossOriginIsolated,false,'Test must run on ordinary static hosting without special headers');
  fs.writeFileSync(path.join(out,'verification.json'),JSON.stringify(report,null,2)+'\n');
}catch(error){
  fs.writeFileSync(path.join(out,'verification.json'),JSON.stringify({status:'failed',error:String(error)},null,2)+'\n');
  if(page)await page.screenshot({path:path.join(out,'browser-failure.png')}).catch(()=>{});
  throw error;
}finally{await browser.close();server.close();}
