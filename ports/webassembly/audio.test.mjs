// SPDX-License-Identifier: MIT
// Real Web Audio and WebKit APIs; an analyser observes the game's output signal.
import assert from 'node:assert/strict';
import fs from 'node:fs';
import http from 'node:http';
import path from 'node:path';
import {fileURLToPath} from 'node:url';
import {webkit,chromium,devices} from 'playwright-core';

const root=fileURLToPath(new URL('../../',import.meta.url));
const site=path.join(root,'build/webassembly/site');
const engine=process.argv.includes('--webkit')?'webkit':'chromium';
const reportPath=path.join(root,'build/webassembly',`audio-${engine}.json`);
fs.writeFileSync(reportPath,JSON.stringify({status:'running',engine})+'\n');
const mime={'.html':'text/html','.js':'text/javascript','.mjs':'text/javascript','.wasm':'application/wasm','.json':'application/json','.css':'text/css'};
const server=http.createServer((req,res)=>{
  const pathname=decodeURIComponent(req.url.split('?')[0]);
  const filename=path.resolve(site,'.'+(pathname==='/'?'/index.html':pathname));
  if(!filename.startsWith(site+path.sep)||!fs.existsSync(filename)){res.writeHead(404);res.end();return;}
  res.writeHead(200,{'Content-Type':mime[path.extname(filename)]||'application/octet-stream'});fs.createReadStream(filename).pipe(res);
}).listen(0,'127.0.0.1');
await new Promise(resolve=>server.on('listening',resolve));
let browser;
try{
  const chrome=process.env.BROWSER_EXECUTABLE||(process.platform==='darwin'?'/Applications/Google Chrome.app/Contents/MacOS/Google Chrome':'/usr/bin/google-chrome');
  browser=await(engine==='webkit'?webkit.launch({headless:true}):chromium.launch({headless:true,executablePath:chrome,args:['--no-sandbox']}));
  const context=await browser.newContext(engine==='webkit'?devices['iPhone 13']:{viewport:{width:1280,height:1050},hasTouch:true});
  // Capture real nodes without changing their behaviour or replacing audio APIs.
  await context.addInitScript(()=>{
    const createGain=AudioContext.prototype.createGain;
    AudioContext.prototype.createGain=function(...args){
      const gain=createGain.apply(this,args);
      if(!window.audioTestGain){window.audioTestGain=gain;window.audioTestContext=this;}
      return gain;
    };
  });
  const page=await context.newPage();
  await page.goto(`http://127.0.0.1:${server.address().port}/`);
  await page.locator('#start').tap();
  await page.waitForFunction(()=>window.vampyr.error||window.vampyr.audio?.state==='running',null,{timeout:20000});
  assert.equal(await page.evaluate(()=>vampyr.error),null);
  const session=await page.evaluate(()=>navigator.audioSession?.type);
  if(engine==='webkit')assert.notEqual(session,undefined,'WebKit must expose the real Audio Session API');
  if(session!==undefined)assert.equal(session,'playback','iOS must use the media-playback session rather than silent-switch-sensitive ambient audio');
  if(session!==undefined)console.log('PASS: playback audio session requested in the browser');
  await page.evaluate(()=>{
    const analyser=audioTestContext.createAnalyser();analyser.fftSize=2048;
    const sink=audioTestContext.createGain();sink.gain.value=0;
    audioTestGain.connect(analyser);analyser.connect(sink);sink.connect(audioTestContext.destination);
    window.audioTestRms=()=>{const samples=new Float32Array(analyser.fftSize);analyser.getFloatTimeDomainData(samples);return Math.sqrt(samples.reduce((sum,value)=>sum+value*value,0)/samples.length);};
  });
  await page.waitForFunction(()=>audioTestRms()>0.005,null,{timeout:20000});
  console.log('PASS: original game music produces nonzero PCM samples after the output gain');
  await page.evaluate(()=>audioTestContext.suspend());
  assert.equal(await page.evaluate(()=>audioTestContext.state),'suspended');
  await page.locator('#sound').tap();await page.locator('#sound').tap();
  await page.waitForFunction(()=>audioTestContext.state==='running',null,{timeout:5000});
  await page.waitForFunction(()=>audioTestRms()>0.005,null,{timeout:10000});
  console.log('PASS: tapping Sound resumes a suspended audio context');
  const checks=['nonzero game audio PCM','resume from Sound gesture'];
  if(session!==undefined)checks.unshift('media playback session');
  const report={status:'passed',engine,version:browser.version(),session:session??null,checks};
  fs.writeFileSync(reportPath,JSON.stringify(report,null,2)+'\n');
}catch(error){
  fs.writeFileSync(reportPath,JSON.stringify({status:'failed',engine,error:String(error)},null,2)+'\n');throw error;
}finally{await browser?.close();server.close();}
