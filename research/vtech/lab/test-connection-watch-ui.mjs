import assert from 'node:assert/strict';
import {chromium} from 'playwright';
const b=await chromium.launch({executablePath:process.env.CHROMIUM_EXECUTABLE,args:['--no-sandbox','--disable-dev-shm-usage']});
for(const width of [390,1440]){
 const p=await b.newPage({viewport:{width,height:844}}),errors=[];p.on('pageerror',e=>errors.push(e.message));
 await p.goto('http://127.0.0.1:4294/research/vtech/lab/game-workbench.html');
 await p.locator('#compile-umc').click();await p.waitForFunction(()=>window.__gameWorkbench.plan);
 await p.locator('#game-speed').selectOption('watch');
 await p.locator('#game-board button').nth(4).click();
 await p.waitForFunction(()=>window.__gameWorkbench.transfer?.progress>0.02);
 const before=await p.evaluate(()=>({crossings:window.__gameWorkbench.machine.crossings,pc:window.__gameWorkbench.pc,cell:window.__gameWorkbench.routeCursor.cell,progress:window.__gameWorkbench.transfer.progress}));
 await p.waitForTimeout(200);
 const after=await p.evaluate(()=>({crossings:window.__gameWorkbench.machine.crossings,pc:window.__gameWorkbench.pc,cell:window.__gameWorkbench.routeCursor.cell,progress:window.__gameWorkbench.transfer.progress}));
 assert.equal(before.crossings,1);assert.equal(after.crossings,1);assert.equal(before.pc,after.pc);assert.ok(after.progress>before.progress);assert.notDeepEqual(after.cell,before.cell);
 await p.locator('#game-pause').click();const halted=await p.evaluate(()=>window.__gameWorkbench.transfer.progress);await p.waitForTimeout(120);assert.equal(await p.evaluate(()=>window.__gameWorkbench.transfer.progress),halted);
 assert.ok(await p.locator('#game-step').isDisabled());assert.ok(await p.locator('#game-board button').nth(0).isDisabled());
 await p.screenshot({path:'/tmp/connection-watch-'+width+'.png',fullPage:true});
 await p.locator('#finish-connection').click();assert.equal(await p.evaluate(()=>window.__gameWorkbench.machine.crossings),1);assert.equal(await p.evaluate(()=>window.__gameWorkbench.transfer),null);
 await p.locator('#watch-connection').click();assert.equal(await p.evaluate(()=>window.__gameWorkbench.machine.crossings),2);await p.locator('#finish-move').click();await p.waitForFunction(()=>!window.__gameWorkbench.busy);
 const snapshot=async()=>p.evaluate(async()=>({crossings:window.__gameWorkbench.machine.crossings,data:window.__gameWorkbench.completed.data,hash:[...new Uint8Array(await crypto.subtle.digest('SHA-256',window.__gameWorkbench.machine.bits))].join(',')}));
 const opening=await snapshot();assert.equal(opening.crossings,12988);
 await p.locator('#game-speed').selectOption('watch');await p.locator('#game-board button').nth(4).click();await p.waitForFunction(()=>window.__gameWorkbench.transfer);await p.locator('#finish-move').click();await p.waitForFunction(()=>!window.__gameWorkbench.busy);const invalid=await snapshot();assert.equal(invalid.crossings-opening.crossings,5818);
 await p.locator('#game-reset').click();await p.locator('#game-speed').selectOption('16384');await p.locator('#game-board button').nth(4).click();await p.waitForFunction(()=>!window.__gameWorkbench.busy);assert.deepEqual(await snapshot(),opening);
 await p.locator('#game-board button').nth(4).click();await p.waitForFunction(()=>!window.__gameWorkbench.busy);assert.deepEqual(await snapshot(),invalid);
 assert.deepEqual(errors,[]);console.log(width,'PASS exact timed route, pause, no premature crossing, finish connection/move, opening and invalid bit-image equivalence');await p.close();
}
await b.close();
