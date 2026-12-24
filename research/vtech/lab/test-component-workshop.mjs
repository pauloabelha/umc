import assert from 'node:assert/strict';
import {chromium} from 'playwright';
import {compileMarbleC} from './marblec.mjs';
import {compileMarbleGame,marbleGameSource} from './marblec-game.mjs';
import {makeCPU} from './bit-cpu.mjs';
import {createHash} from 'node:crypto';
const c=compileMarbleGame(makeCPU({dataBits:32,slots:128,strategy:'shared-alu'}));
assert.equal(createHash('sha256').update(c.rom).digest('hex'),'7a8c8ff33eb7aa49c1839e2feedf7cce99a3ba9413ed8b6ff2fbd953be2ab5ef');
assert.equal(c.origins.length,128);
assert.ok(c.origins.every(a=>a.length>0));
for(const spans of c.origins)for(const s of spans)assert.ok(s.start>=0&&s.end>s.start&&s.end<=marbleGameSource().length);
assert.ok(c.origins.some(a=>a.length>1),'hash-consing source aliases must survive');
const example=compileMarbleC('bit a; if (a) { halt(); } else { halt(); }');
assert.equal(example.origins[0].length,2);
const browser=await chromium.launch({executablePath:process.env.CHROMIUM_EXECUTABLE,args:['--no-sandbox','--disable-dev-shm-usage']});
try{
 for(const width of [320,390,1440]){
  const p=await browser.newPage({viewport:{width,height:844}}),errors=[];p.on('pageerror',e=>errors.push(e.message));
  await p.goto('http://127.0.0.1:4294/');await p.waitForURL('**/game-workbench.html');
  await p.locator('#compile-umc').click();await p.waitForFunction(()=>window.__gameWorkbench?.plan);
  assert.equal(await p.locator('#component-tabs button').count(),16);
  const bounds=await p.evaluate(()=>({a:document.querySelector('.live-game').getBoundingClientRect().toJSON(),b:document.querySelector('.live-circuit').getBoundingClientRect().toJSON(),overflow:document.documentElement.scrollWidth>innerWidth}));
  assert.ok(bounds.a.right<=bounds.b.left&&Math.abs(bounds.a.top-bounds.b.top)<3);assert.equal(bounds.overflow,false);
  await p.locator('#view-vtech').click();assert.ok(await p.locator('#vtech-blocked').isVisible());assert.equal(await p.locator('#layout-map').isVisible(),false);
  await p.locator('#view-umc').click();assert.ok(await p.locator('#layout-map').isVisible());
  await p.locator('#game-speed').selectOption('flow');await p.locator('#route-speed').fill('0');assert.equal(await p.locator('#route-speed-value').innerText(),'0.25×');
  await p.locator('#game-board button').nth(4).click();await p.waitForFunction(()=>window.__gameWorkbench.transfer?.progress>0);
  const n=await p.evaluate(()=>window.__gameWorkbench.machine.crossings);assert.equal(n,1);await p.waitForTimeout(120);assert.equal(await p.evaluate(()=>window.__gameWorkbench.machine.crossings),n);
  await p.locator('#route-speed').fill('4');assert.equal(await p.locator('#route-speed-value').innerText(),'4×');
  await p.waitForFunction(()=>window.__gameWorkbench.machine.crossings>=2&&window.__gameWorkbench.transfer?.progress>0);
  await p.locator('#game-pause').click();const paused=await p.evaluate(()=>({n:window.__gameWorkbench.machine.crossings,q:window.__gameWorkbench.transfer.progress,pc:window.__gameWorkbench.pc}));
  await p.waitForTimeout(150);assert.deepEqual(await p.evaluate(()=>({n:window.__gameWorkbench.machine.crossings,q:window.__gameWorkbench.transfer.progress,pc:window.__gameWorkbench.pc})),paused);
  assert.match(await p.locator('#source-state').innerText(),/intermediate traversal/);assert.match(await p.locator('#source-origins').innerText(),/L\d+/);
  await p.screenshot({path:'/tmp/umc-coherent-'+width+'.png'});
  for(const id of ['t-gate','closed-loop','two-tracks','not','and','nand','half-adder','two-bit-counter']){
   await p.locator('[data-component-tab="'+id+'"]').click();await p.waitForFunction(id=>window.__componentWorkshop?.run?.spec.id===id,id);
   assert.ok(await p.locator('#lesson-canvas').isVisible());assert.equal(await p.evaluate(()=>window.__componentWorkshop.top.ids.length),await p.evaluate(()=>window.__componentWorkshop.run.scene.bodies.length-1));
   assert.ok(await p.evaluate(()=>{const a=document.getElementById('lesson-canvas').getContext('2d').getImageData(0,0,650,360).data;return a.some((v,i)=>i%4===0&&v!==234);}));
   await p.locator('#lesson-speed').selectOption('16');await p.locator('#lesson-run').click();await p.waitForFunction(()=>window.__componentWorkshop.run.verdict==='pass',{},{timeout:30000});
   assert.equal(await p.locator('#lesson-verdict').innerText(),'PASS');assert.equal(await p.evaluate(()=>window.__gameWorkbench.machine.crossings),paused.n);
  }
  await p.locator('[data-component-tab="decjz"]').click();assert.match(await p.locator('#lesson-page').innerText(),/No geometry emitted/);assert.equal(await p.locator('#lesson-canvas').count(),0);
  await p.locator('[data-component-tab="tic-tac-toe"]').click();assert.equal(await p.evaluate(()=>window.__gameWorkbench.machine.crossings),paused.n);
  await p.locator('#finish-move').click();await p.waitForFunction(()=>!window.__gameWorkbench.busy);assert.equal(await p.evaluate(()=>window.__gameWorkbench.machine.crossings),12988);
  assert.match(await p.locator('#game-board button').nth(4).getAttribute('aria-label'),/X/);
  assert.match(await p.locator('#source-state').innerText(),/HALT/);
  assert.deepEqual(errors,[]);console.log(width,'PASS side-by-side, mode gate, speed, source origins, eight semantic components, same paused game and finish');await p.close();
 }
}finally{await browser.close();}
