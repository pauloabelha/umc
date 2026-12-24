import assert from 'node:assert/strict';
import {chromium} from 'playwright';
import {INPUT} from './cpu-tic-tac-toe.mjs';
const browser=await chromium.launch({executablePath:process.env.CHROMIUM_EXECUTABLE,args:['--no-sandbox','--disable-dev-shm-usage']});
const long=process.argv.includes('--long'),moves=long?[1,0,5,2,6,3,7,7,4]:[4,4,0,8,1,2,3,5,6];
for(const width of long?[390]:[390,1440]){
 const page=await browser.newPage({viewport:{width,height:844}}),errors=[];page.on('pageerror',e=>errors.push(e.message));
 await page.goto('http://127.0.0.1:4294/research/vtech/lab/game-workbench.html');
 await page.locator('#compile-umc').click();await page.waitForFunction(()=>window.__gameWorkbench.plan);
 const run=async mode=>{
   await page.locator('#game-reset').click();await page.locator('#game-speed').selectOption(mode);
   await page.evaluate(()=>{
     const {machine,cpu}=window.__gameWorkbench;
     const oracle={bits:machine.bits.slice(),cursor:machine.cursor,crossings:0,events:[],counts:[],begin:0,first:false};
     // Independent oracle: explicit Boolean truth table and fixed wire array,
     // no invocation of the app's crossSL, step, tick, or source interpreter.
     const original=machine.step.bind(machine);
     machine.step=()=>{
       if(oracle.cursor<0)throw Error('Crossing after terminal');
       if(oracle.first){if(machine.cursor!==oracle.cursor||machine.bits.some((v,i)=>v!==oracle.bits[i]))throw Error('Host altered state outside input latch contract');oracle.first=false;}
       const cursor=oracle.cursor,site=Math.floor(cursor/2),entrance=cursor%2,old=oracle.bits[site],out=entrance===1?2:(old===0?0:1),next=cpu.wire[3*site+out],bit=old===0?1:0;
       oracle.bits[site]=bit;oracle.cursor=next;oracle.crossings++;
       const got=original();
       if(!got||got.site!==site||got.entrance!==(entrance?'L':'S')||got.old!==old||got.out!==out||got.next!==next||got.bit!==bit||machine.cursor!==next||machine.bits[site]!==bit||machine.crossings!==oracle.crossings)throw Error('Primitive crossing mismatch '+oracle.crossings);
       oracle.events.push(cursor,old,out,next);
       return got;
     };
     window.__independentAudit={oracle};
   });
   // Read the actual input register indices declared by the game source (also
   // verified by the separate source/ROM tests). Do not infer from output.
   for(const [move,square] of moves.entries()){
     if(await page.locator('#game-board button').nth(square).isDisabled())break;
     await page.evaluate(({square,indices})=>{
       const {cpu}=window.__gameWorkbench,o=window.__independentAudit.oracle;
       if(o.cursor!==-2&&o.crossings!==0)throw Error('Input before HALT');
       o.begin=o.crossings;
       for(let j=0;j<4;j++){const i=cpu.copies['D'+indices[j]][0],v=(square>>j)&1;o.bits[i]=v;o.bits[i+1]=v;}
       o.cursor=cpu.entries[0];o.first=true;
     },{square,indices:INPUT});
     await page.locator('#game-board button').nth(square).click();
     if(mode==='watch'){
       await page.waitForFunction(()=>window.__gameWorkbench.transfer?.progress>0);
       const n=await page.evaluate(()=>window.__gameWorkbench.machine.crossings);
       await page.locator('#game-pause').click();
       await page.waitForTimeout(70);
       assert.equal(await page.evaluate(()=>window.__gameWorkbench.machine.crossings),n);
       if(long&&move===moves.length-1){
         const q=await page.evaluate(()=>window.__gameWorkbench.transfer.progress);
         await page.locator('#game-pause').click();
         await page.waitForFunction(q=>window.__gameWorkbench.transfer?.progress>q,q);
         assert.equal(await page.evaluate(()=>window.__gameWorkbench.machine.crossings),n);
       }
       await page.locator('#finish-connection').click();assert.equal(await page.evaluate(()=>window.__gameWorkbench.machine.crossings),n);
       await page.locator('#watch-connection').click();assert.equal(await page.evaluate(()=>window.__gameWorkbench.machine.crossings),n+1);
       await page.locator('#finish-move').click();
     }else if(mode==='1'){
       await page.waitForFunction(()=>window.__gameWorkbench.busy&&!window.__gameWorkbench.playing);
       await page.locator('#game-step').click();
       await page.locator('#game-instruction').click();
       await page.locator('#finish-move').click();
     }
     await page.waitForFunction(()=>!window.__gameWorkbench.busy);
     await page.evaluate(()=>{const {machine}=window.__gameWorkbench,o=window.__independentAudit.oracle;
       if(o.cursor!==-2||machine.cursor!==o.cursor||machine.crossings!==o.crossings||machine.bits.some((v,i)=>v!==o.bits[i]))throw Error('Independent halt state mismatch');
       o.counts.push(o.crossings-o.begin);
     });
   }
   return page.evaluate(async()=>{const o=window.__independentAudit.oracle,bytes=new Int32Array(o.events);return {crossings:o.crossings,counts:o.counts,trace:[...new Uint8Array(await crypto.subtle.digest('SHA-256',bytes))].map(n=>n.toString(16).padStart(2,'0')).join(''),state:[...new Uint8Array(await crypto.subtle.digest('SHA-256',o.bits))].map(n=>n.toString(16).padStart(2,'0')).join('')};});
 };
 const results={};for(const mode of long?['16384','watch']:['256','2048','16384','1','watch'])results[mode]=await run(mode);
 if(long){assert.equal(results.watch.counts.length,9);assert.equal(results.watch.counts.at(-1),35578);assert.equal(await page.evaluate(()=>window.__gameWorkbench.completed.data),2112226);}
 for(const result of Object.values(results))assert.deepEqual(result,results['16384']);
 assert.deepEqual(errors,[]);console.log(JSON.stringify({width,modes:Object.keys(results),verified:results['16384']}));
 await page.close();
}
await browser.close();
