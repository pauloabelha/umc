import assert from 'node:assert/strict';
import {chromium} from 'playwright';
const b=await chromium.launch({executablePath:process.env.CHROMIUM_EXECUTABLE,args:['--no-sandbox','--disable-dev-shm-usage']});
for(const width of [390,1440]){
 const p=await b.newPage({viewport:{width,height:width===390?844:1000}}),errors=[];p.on('pageerror',e=>errors.push(e.message));
 await p.goto('http://127.0.0.1:4294/research/vtech/lab/bit-cpu.html');
 assert.equal(await p.locator('.site').count(),944);
 await p.locator('#instruction').click();assert.equal(await p.locator('#value').innerText(),'6'); // bit0 1 -> 0, carry PC1
 await p.locator('#speed').selectOption('64');await p.locator('#run').click();await p.waitForFunction(()=>window.__bitCPU.machine.cursor===-2);
 assert.equal(await p.locator('#value').innerText(),'8');await p.screenshot({path:'/tmp/vtech-cpu-'+width+'.png',fullPage:true});
 await p.locator('#example').selectOption('decrement');await p.locator('#run').click();await p.waitForFunction(()=>window.__bitCPU.machine.cursor===-2);
 assert.equal(await p.locator('#value').innerText(),'6');assert.deepEqual(errors,[]);
 console.log(width,'PASS increment, decrement, same topology, instruction step, halt');await p.close();
}await b.close();
