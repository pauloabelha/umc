import assert from 'node:assert/strict';
import {chromium} from 'playwright';
const b=await chromium.launch({executablePath:process.env.CHROMIUM_EXECUTABLE,args:['--no-sandbox','--disable-dev-shm-usage']});
for(const width of [390,1440]){
 const p=await b.newPage({viewport:{width,height:844}}),errors=[];p.on('pageerror',e=>errors.push(e.message));
 await p.goto('http://127.0.0.1:4294/research/vtech/lab/marblec.html');
 await p.locator('#example').selectOption('countdown');
 await p.locator('#hardware-slots').selectOption('2');
 assert.match(await p.locator('#capacity-gates').innerText(),/Rejected/);
 assert.equal(await p.locator('#run').isDisabled(),true);
 assert.equal(await p.locator('#download-plan').isDisabled(),true);
 for(const slots of [2,4,8,16]){
  await p.locator('#hardware-slots').selectOption(String(slots));
  await p.locator('#source').fill('bit flag = 0; flip(flag); halt();');
  await p.locator('#compile').click();
  assert.equal(await p.evaluate(()=>window.__marblec.cpu.slots),slots);
  assert.equal(await p.evaluate(()=>window.__marblec.machine.cpu.slots),slots);
  await p.waitForFunction(()=>/^Fixed wire SHA-256: [0-9a-f]{64}$/.test(document.getElementById('fingerprint').textContent));
  const fingerprint=await p.locator('#fingerprint').innerText();
  await p.locator('#run').click();await p.waitForFunction(()=>window.__marblec.machine.cursor===-2);
  assert.equal(await p.evaluate(()=>window.__marblec.machine.observe().data),1);
  await p.locator('#asm').fill('TGL 0, done, done\ndone: HALT');
  await p.locator('#initial-data').fill('1');await p.locator('#assemble').click();
  await p.locator('#run').click();await p.waitForFunction(()=>window.__marblec.machine.cursor===-2);
  assert.equal(await p.evaluate(()=>window.__marblec.machine.observe().data),0);
  assert.equal(await p.locator('#fingerprint').innerText(),fingerprint);
  await p.locator('#layout').click();
  assert.equal(await p.evaluate(()=>window.__marblec.plan.physicalReady),false);
  assert.match(await p.locator('#board-fit').innerText(),/exceeds/);
  const bounds=await p.evaluate(()=>window.__marblec.plan.stats.bounds);
  for(const [i,k] of ['x','y','z'].entries())await p.locator('#board-'+k).fill(String(bounds[i]));
  assert.match(await p.locator('#board-fit').innerText(),/fits; clearance unverified/);
  assert.match(await p.locator('#capacity-gates').innerText(),/Blocked/);
  for(const k of ['x','y','z'])await p.locator('#board-'+k).fill('64');
 }
 assert.deepEqual(errors,[]);console.log(width,'PASS 2/4/8/16 fixed topology, rejection, independent board fit, explicit physics gate');await p.close();
}await b.close();
