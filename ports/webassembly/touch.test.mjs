// SPDX-License-Identifier: MIT
// Complete game flow through touch controls, without hardware keyboard events.
import assert from 'node:assert/strict';
import fs from 'node:fs';
import http from 'node:http';
import path from 'node:path';
import {fileURLToPath} from 'node:url';
import {chromium,webkit,devices} from 'playwright-core';

const root=fileURLToPath(new URL('../../',import.meta.url)),out=path.join(root,'build/webassembly'),site=path.join(out,'site');
const engine=process.argv.includes('--webkit')?'webkit':'chromium';
const mime={'.html':'text/html','.js':'text/javascript','.mjs':'text/javascript','.wasm':'application/wasm','.json':'application/json','.css':'text/css'};
const server=http.createServer((req,res)=>{
  const pathname=decodeURIComponent(req.url.split('?')[0]);
  if(pathname==='/touch-fixture.html'){
    const html=fs.readFileSync(path.join(site,'index.html'),'utf8').replace(/<script type="module" src="main\.js[^\"]*"><\/script>/,'');
    res.writeHead(200,{'Content-Type':'text/html'});res.end(html);return;
  }
  const filename=path.resolve(site,'.'+(pathname==='/'?'/index.html':pathname));
  if(!filename.startsWith(site+path.sep)||!fs.existsSync(filename)){res.writeHead(404);res.end();return;}
  res.writeHead(200,{'Content-Type':mime[path.extname(filename)]||'application/octet-stream'});fs.createReadStream(filename).pipe(res);
}).listen(0,'127.0.0.1');
await new Promise(resolve=>server.on('listening',resolve));
const reportPath=path.join(out,`touch-${engine}.json`);
fs.writeFileSync(reportPath,JSON.stringify({status:'running',engine})+'\n');
let browser,page;
try{
  const chrome=process.env.BROWSER_EXECUTABLE||(process.platform==='darwin'?'/Applications/Google Chrome.app/Contents/MacOS/Google Chrome':'/usr/bin/google-chrome');
  browser=await(engine==='webkit'?webkit.launch({headless:true}):chromium.launch({headless:true,executablePath:chrome,args:['--no-sandbox']}));
  const context=await browser.newContext({...devices['iPhone 13']});page=await context.newPage();
  await page.goto(`http://127.0.0.1:${server.address().port}/`);
  assert.equal(await page.locator('#touch-controls').count(),1,'The game needs an on-screen control panel');
  assert.equal(await page.locator('#touch-controls').isVisible(),true,'Touch devices should get controls automatically');
  const button=name=>page.getByRole('button',{name,exact:true});
  assert.equal(await button('Create (C)').isDisabled(),true,'Controls must not send keys before the game starts');
  await page.evaluate(()=>{document.querySelector('#start').onclick=()=>vampyr.start({fast:true,mute:true,seed:123});});
  async function healthy(){assert.equal(await page.evaluate(()=>vampyr.error),null);}
  async function text(value){await page.waitForFunction(value=>vampyr.error||vampyr.text.some(line=>line.includes(value)),value,{timeout:15000});await healthy();}
  async function polling(){await page.waitForFunction(()=>vampyr.error||vampyr.input==='polling',null,{timeout:15000});await healthy();}
  async function saved(x){await page.waitForFunction(x=>vampyr.error||vampyr.save?.[61]===x,x,{timeout:15000});await healthy();}
  async function more(open){const node=page.locator('#touch-more');if(await node.evaluate(el=>el.open)!==open)await node.locator('summary').tap();}
  await page.locator('#start').tap();await text('[J]ourney Onward');
  await button('Create (C)').tap();await text('Enter name');
  await page.getByLabel('Name or amount').fill('TOUCHTEST');await button('Type text').tap();
  assert.equal(await page.getByLabel('Name or amount').inputValue(),'');
  await button('Enter / wait').tap();await text('Race :');
  await more(true);await page.locator('#touch-letters [data-key="H"]').tap();await more(false);
  await text('Physical Strength');await button('Continue / Space').tap();await text('Keep player');await button('Yes (Y)').tap();
  await text('Skill point(s)');
  for(let i=0;i<10;i++)await button('+10').tap();await button('Enter / wait').tap();
  for(let i=0;i<9;i++)await button('+10').tap();await button('Enter / wait').tap();
  await saved(42);
  let save=await page.evaluate(()=>vampyr.save);assert.equal(save.length,77);
  assert.deepEqual(save.slice(0,11),[10,...Buffer.from('TOUCHTEST ')]);
  await button('Journey (J)').tap();await polling();
  await button('Move right').tap();await button('Save / swap (S)').tap();await text('Save the game?');await button('Yes (Y)').tap();await saved(43);
  save=await page.evaluate(()=>vampyr.save);assert.deepEqual(save.slice(61,63),[43,42],'One direction tap must be exactly one movement');
  await button('Save / swap (S)').tap();await button('No (N)').tap();await text('Not saved.');
  assert.deepEqual(await page.evaluate(()=>vampyr.save),save,'No must leave the saved record unchanged');
  await page.screenshot({path:path.join(out,`touch-${engine}-portrait.png`)});
  await page.setViewportSize({width:844,height:390});
  await button('Move left').tap();await button('Save / swap (S)').tap();await button('Yes (Y)').tap();await saved(42);
  assert.deepEqual((await page.evaluate(()=>vampyr.save)).slice(61,63),[42,42]);
  await page.screenshot({path:path.join(out,`touch-${engine}-landscape.png`)});
  const canvasBox=await page.locator('canvas').boundingBox();
  assert.ok(canvasBox.y>=0&&canvasBox.y+canvasBox.height<=390,'The whole game must remain visible above the landscape screen edge');
  await more(true);await button('Quit (Q)').tap();await text('Are you sure?');await button('Yes (Y)').tap();
  await page.waitForFunction(()=>vampyr.mode==='stopped',null,{timeout:15000});await healthy();
  assert.equal(await button('Create (C)').isDisabled(),true,'Controls must stop sending after exit');
  console.log('PASS: touch-only character creation, text entry, skill allocation, one-step movement, saving and quit in portrait/landscape');
  const before=await page.evaluate(()=>vampyr.save);
  await page.reload();assert.deepEqual(await page.evaluate(()=>vampyr.save),before);
  const fixture=await context.newPage();await fixture.goto(`http://127.0.0.1:${server.address().port}/touch-fixture.html`);
  await fixture.evaluate(async()=>{
    const {TouchControls}=await import('./touch.js');window.sentKeys=[];
    window.touchFixture=new TouchControls(document.querySelector('#touch-controls'),{
      send:keys=>{sentKeys.push([...keys]);return true;},focusGame:()=>document.querySelector('canvas').focus({preventScroll:true}),
    });touchFixture.setEnabled(true);
  });
  const plus=fixture.getByRole('button',{name:'Increase skill',exact:true});
  await plus.tap();await fixture.waitForTimeout(600);
  assert.deepEqual(await fixture.evaluate(()=>sentKeys),[['+']],'A single tap must not double-fire or repeat after release');
  await fixture.evaluate(()=>{sentKeys=[];});
  await fixture.getByLabel('Name or amount').fill('Y');await fixture.getByRole('button',{name:'Type text',exact:true}).tap();
  assert.deepEqual(await fixture.evaluate(()=>sentKeys),[['Y']],'Typing must not append a turn-consuming Enter');
  if(engine==='chromium'){
    const cdp=await context.newCDPSession(fixture);
    async function hold(){
      await fixture.evaluate(()=>{sentKeys=[];});await plus.scrollIntoViewIfNeeded();
      const box=await plus.boundingBox();
      await cdp.send('Input.dispatchTouchEvent',{type:'touchStart',touchPoints:[{x:box.x+box.width/2,y:box.y+box.height/2,id:1}]});
      await fixture.waitForTimeout(650);assert.ok((await fixture.evaluate(()=>sentKeys.length))>1,'Holding + must repeat');
    }
    async function stopped(){
      const count=await fixture.evaluate(()=>sentKeys.length);await fixture.waitForTimeout(250);
      assert.equal(await fixture.evaluate(()=>sentKeys.length),count,'No repeated keys may leak after cancellation');
    }
    await hold();await cdp.send('Input.dispatchTouchEvent',{type:'touchCancel',touchPoints:[]});await stopped();
    await hold();await fixture.evaluate(()=>window.dispatchEvent(new Event('blur')));
    await cdp.send('Input.dispatchTouchEvent',{type:'touchEnd',touchPoints:[]});await stopped();
    await hold();await fixture.evaluate(()=>touchFixture.show(false));
    await cdp.send('Input.dispatchTouchEvent',{type:'touchEnd',touchPoints:[]});await stopped();
    await fixture.evaluate(()=>touchFixture.show(true));await hold();await fixture.evaluate(()=>touchFixture.setEnabled(false));
    await cdp.send('Input.dispatchTouchEvent',{type:'touchEnd',touchPoints:[]});await stopped();
  }
  console.log('PASS: no duplicate taps, no implicit Enter from text entry, and no held-key leakage');
  const checks=['touch-only creation and name entry','letter keys and confirmation prompts','skill allocation','exact one-step movement','portrait and landscape controls','save and quit','save persistence','single-tap and text-entry safety'];
  if(engine==='chromium')checks.push('held-key cancellation on pointer cancel, blur, hide and exit');
  fs.writeFileSync(reportPath,JSON.stringify({status:'passed',engine,version:browser.version(),checks},null,2)+'\n');
}catch(error){
  fs.writeFileSync(reportPath,JSON.stringify({status:'failed',engine,error:String(error)},null,2)+'\n');
  if(page)await page.screenshot({path:path.join(out,`touch-${engine}-failure.png`)}).catch(()=>{});throw error;
}finally{await browser?.close();server.close();}
