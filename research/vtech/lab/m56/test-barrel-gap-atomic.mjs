// Counterfactual seam stress: reuse observed M18 outlet time gaps at a fixed
// synthetic M56 inlet. This does NOT transfer the measured outlet state or
// claim that a stock connecting track exists. Matched solo trials distinguish
// pair interactions from isolated M56 failures. No state resets inside a pair.
import {readFileSync} from 'node:fs';
import {run} from './barrel-gap-runner.mjs';
const rows=readFileSync(new URL('../booklet/receipts/umc-m18-smooth-exit-state.jsonl',import.meta.url),'utf8').trim().split('\n').map(JSON.parse);
for(let i=0;i<rows.length;i++){
 const row=rows[i];if(!row.pass)continue;
 const exits=row.exits.map((e,j)=>({...e,material:row.order[j]})).sort((a,b)=>a.tick-b.tick);
 const commands=exits.map((e,j)=>({at:(e.tick-exits[0].tick)/960,material:e.material,s:-.075,gap:.14,normal:.16,tangent:.35,offset:0}));
 const solo=[];for(const cmd of commands)solo.push((await run([{...cmd,at:0}]))[0]);
 const pair=await run(commands);
 console.log(JSON.stringify({sourceRow:i,outlet:exits,spacing:commands[1].at,solo,pair,soloPass:solo.every(r=>r.pass),pairPass:pair.every(r=>r.pass)}));
}
