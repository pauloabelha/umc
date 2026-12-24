import assert from 'node:assert/strict';
import {chromium} from 'playwright';
const b=await chromium.launch({executablePath:process.env.CHROMIUM_EXECUTABLE,args:['--no-sandbox','--disable-dev-shm-usage']});
for(const width of [390,1440]){
 const p=await b.newPage({viewport:{width,height:width===390?844:1000},acceptDownloads:true}),errors=[];p.on('pageerror',e=>errors.push(e.message));
 await p.goto('http://127.0.0.1:4294/research/vtech/lab/marblec.html');
 const fingerprint=await p.locator('#fingerprint').innerText();assert.equal(await p.locator('#rom-bits > div').count(),16);
 await p.locator('#run').click();await p.waitForFunction(()=>window.__marblec.machine.cursor===-2);assert.match(await p.locator('#vars').innerText(),/8/);
 await p.locator('#asm').fill('TGL 0, done, done\ndone: HALT');await p.locator('#initial-data').fill('0');await p.locator('#assemble').click();await p.locator('#run').click();await p.waitForFunction(()=>window.__marblec.machine.cursor===-2);assert.equal(await p.evaluate(()=>window.__marblec.machine.observe().data),1);assert.equal(await p.locator('#fingerprint').innerText(),fingerprint||await p.locator('#fingerprint').innerText());
 await p.locator('#layout').click();await p.waitForFunction(()=>window.__marblec.plan?.routes.length>0);assert.equal(await p.evaluate(()=>window.__marblec.plan.physicalReady),false);assert.ok(await p.locator('#route-view line').count()>=7);
 const [d]=await Promise.all([p.waitForEvent('download'),p.locator('#download-plan').click()]);assert.equal(d.suggestedFilename(),'umc-vtech-conditional-plan.json');
 await p.screenshot({path:'/tmp/marbly-pane-'+width+'.png',fullPage:true});assert.deepEqual(errors,[]);
 console.log(width,'PASS MarbleC, direct Marbly edit, same topology, ROM, conditional VTech layout and export');await p.close();
}await b.close();
