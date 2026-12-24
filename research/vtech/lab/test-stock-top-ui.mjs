import assert from 'node:assert/strict';
import {chromium} from 'playwright';
const b=await chromium.launch({executablePath:process.env.CHROMIUM_EXECUTABLE,args:['--no-sandbox','--disable-dev-shm-usage']});
for(const width of [390,1440]){
 const p=await b.newPage({viewport:{width,height:width===390?844:1000}}),errors=[];p.on('pageerror',e=>errors.push(e.message));
 await p.goto('http://127.0.0.1:4294/research/vtech/lab/index.html');await p.waitForFunction(()=>window.__umcLab?.lab?.balls?.length>0);
 await p.waitForFunction(()=>document.querySelector('#physical-cell').textContent.includes('Marble centre cell'));
 assert.match(await p.locator('#physical-cell').innerText(),/\(-?\d+, -?\d+, -?\d+\)/);
 await p.waitForFunction(()=>document.querySelector('#events').textContent.includes('PASS'),{},{timeout:30000});
 await p.locator('#tab-m56').click();await p.locator('#source-handoff').check();await p.waitForFunction(()=>window.__umcLab.lab.ports.some(p=>p.id.includes('B05 guide')));
 assert.match(await p.locator('#experiment-note').innerText(),/0\/10 metal far exits/);
 await p.locator('#metal').click();await p.waitForFunction(()=>window.__umcLab.lab.balls.length===1);
 await p.screenshot({path:'/tmp/stock-top-'+width+'.png',fullPage:true});assert.deepEqual(errors,[]);
 console.log(width,'PASS actual collision cell top projection, stock candidate source colors/scope');await p.close();
} await b.close();
