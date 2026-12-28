// Read only previously emitted native barrel receiver crossings. These are
// observed time gaps at the barrel's outlet, NOT the sorter inlet. A connecting
// track may alter the gap. The earlier sorter streams deliberately injected
// at .5/.8/1.1 seconds, so neither test closes the composed pair contract.
import {readFileSync} from 'node:fs';
import assert from 'node:assert/strict';
import {DT} from './dynamics.mjs';
const files=['umc-m18-smooth-pairs.jsonl','umc-m18-passive-screen.jsonl','umc-m18-dwell-screen.jsonl'];
const reports=files.map(file=>{
 const rows=readFileSync(new URL('../receipts/'+file,import.meta.url),'utf8').trim().split('\n').map(JSON.parse);
 const gaps=[],orders={ordinaryFirst:0,metalFirst:0,sameTick:0};
 for(const row of rows.filter(r=>r.pass)){
  const exits=row.exits?row.exits.map((e,i)=>({...e,type:row.order[i]})):row.rows.map(b=>({...b.exit,type:b.type}));
  assert.equal(exits.length,2);assert.ok(exits.every(e=>e.correct&&Number.isInteger(e.tick)));
  assert.deepEqual(exits.map(e=>e.type).sort(),['metal','ordinary']);
  exits.sort((a,b)=>a.tick-b.tick);
  const gap=exits[1].tick-exits[0].tick;gaps.push(gap);
  if(!gap)orders.sameTick++;else orders[exits[0].type+'First']++;
 }
 gaps.sort((a,b)=>a-b);const n=gaps.length,medianTicks=(gaps[(n-1)>>1]+gaps[n>>1])/2;
 return {file,attempts:rows.length,successfulPairs:n,minSeconds:gaps[0]*DT,medianSeconds:medianTicks*DT,maxSeconds:gaps.at(-1)*DT,underHalfSecond:gaps.filter(t=>t*DT<.5).length,orders,gapTicks:gaps};
});
console.log(JSON.stringify({dt:DT,sorterExistingStreamSpacingSeconds:[.5,.8,1.1],reports,scope:'Outlet times only. Missing velocity/spin at exit and an actual barrel-to-sorter route; no claim of sorter entry spacing or pair refinement.'},null,2));
