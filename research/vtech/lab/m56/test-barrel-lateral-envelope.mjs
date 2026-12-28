// Counterfactual seam stress: only lateral offset changes, not the input
// velocity, spin, field, timing, or geometry. Both signs test an unknown
// alignment. Neither sign is a measured port-to-port transformation.
import {readFileSync} from 'node:fs';
import {run} from './barrel-gap-runner.mjs';
const rows=readFileSync(new URL('../booklet/receipts/umc-m18-smooth-exit-state.jsonl',import.meta.url),'utf8').trim().split('\n').map(JSON.parse);
for(const [sourceRow,row] of rows.entries()){
 if(!row.pass)continue;
 const outlet=row.exits.map((e,j)=>({...e,material:row.order[j]})).sort((a,b)=>a.tick-b.tick);
 for(const alignment of [1,-1]){
  const commands=outlet.map(e=>({at:(e.tick-outlet[0].tick)/960,material:e.material,s:-.075,gap:.14,normal:.16,tangent:.35,offset:alignment*e.position[2]}));
  const solo=[];for(const cmd of commands)solo.push((await run([{...cmd,at:0}]))[0]);
  const pair=await run(commands);
  console.log(JSON.stringify({sourceRow,alignment,outlet,spacing:commands[1].at,solo,pair,soloPass:solo.every(r=>r.pass),pairPass:pair.every(r=>r.pass)}));
 }
}
