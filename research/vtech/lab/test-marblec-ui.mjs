import assert from 'node:assert/strict';
import {chromium} from 'playwright';
const b=await chromium.launch({executablePath:process.env.CHROMIUM_EXECUTABLE,args:['--no-sandbox','--disable-dev-shm-usage']});
for(const width of [390,1440]){
 const p=await b.newPage({viewport:{width,height:width===390?844:1000}}),errors=[];p.on('pageerror',e=>errors.push(e.message));
 await p.goto('http://127.0.0.1:4294/research/vtech/lab/marblec.html');
 assert.match(await p.locator('#allocation').innerText(),/5\/16/);await p.locator('#run').click();await p.waitForFunction(()=>window.__marblec.machine.cursor===-2);assert.match(await p.locator('#vars').innerText(),/8/);
 const count=await p.evaluate(()=>window.__marblec.cpu.initial.length);
 await p.locator('#example').selectOption('countdown');assert.match(await p.locator('#allocation').innerText(),/9\/16/);
 await p.locator('#run').click();await p.waitForFunction(()=>window.__marblec.machine.cursor===-2,{},{timeout:30000});assert.match(await p.locator('#vars').innerText(),/0/);
 assert.equal(await p.evaluate(()=>window.__marblec.cpu.initial.length),count);
 await p.screenshot({path:'/tmp/marblec-'+width+'.png',fullPage:true});
 await p.locator('#source').fill('u4 x; u4 y; halt();');await p.locator('#compile').click();assert.match(await p.locator('#error').innerText(),/Allocation exceeds/);assert.deepEqual(errors,[]);
 console.log(width,'PASS compiled increment and countdown, unchanged hardware, capacity rejection');await p.close();
}await b.close();
