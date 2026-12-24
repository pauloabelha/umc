import assert from 'node:assert/strict';
import {chromium} from 'playwright';
const b=await chromium.launch({executablePath:process.env.CHROMIUM_EXECUTABLE,args:['--no-sandbox','--disable-dev-shm-usage']});
for(const width of [390,1440]){
 const p=await b.newPage({viewport:{width,height:width===390?844:1000}}),errors=[];p.on('pageerror',e=>errors.push(e.message));
 await p.goto('http://127.0.0.1:4294/research/vtech/lab/marblec.html');await p.locator('#cell-mode').check();await p.waitForFunction(()=>window.__marblec.plan?.routes.length>0);
 await p.locator('#step').click();assert.equal(await p.evaluate(()=>window.__marblec.pending),true);
 const before=await p.evaluate(()=>({crossings:window.__marblec.machine.crossings,cell:window.__marblec.transfer.locate().cell,offset:window.__marblec.transfer.offset}));
 await p.locator('#cell-step').click();const after=await p.evaluate(()=>({crossings:window.__marblec.machine.crossings,cell:window.__marblec.transfer.locate().cell,offset:window.__marblec.transfer.offset}));
 assert.equal(before.crossings,after.crossings);assert.equal(after.offset,before.offset+1);assert.ok(after.cell.every(Number.isInteger));assert.ok(after.cell.some((v,i)=>v!==before.cell[i]));
 await p.screenshot({path:'/tmp/top-lattice-'+width+'.png',fullPage:true});
 await p.locator('#finish-transfer').click();assert.equal(await p.evaluate(()=>window.__marblec.pending),false);await p.locator('#step').click();assert.equal(await p.evaluate(()=>window.__marblec.machine.crossings),before.crossings+1);await p.locator('#cell-mode').uncheck();
 assert.deepEqual(errors,[]);console.log(width,'PASS actual routed cell cursor, no next crossing during transfer, compressed finish, layer view');await p.close();
}await b.close();
