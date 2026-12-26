import assert from 'node:assert/strict';
import {writeFileSync} from 'node:fs';
import {initial,expected,decode,names,entries,wiring} from './bidirectional-two-bit.mjs';
import {OneBarrelNet,compareCrossing,equalBits} from '../engine/one-barrel-net.mjs';
import {crossSL} from '../engine/sl-network.mjs';
const schedules=[{priority:'control',idle:'hold'},{priority:'helper',idle:'drain'},...Array.from({length:100},(_,i)=>({priority:'random',idle:['hold','drain','random'][i%3],seed:i+1}))];
let runs=0,calls=0,contacts=0;
const examples=[];
function request(net,q,cursor,value,op){
 const rows=[];
 while(cursor>=0){
  assert(rows.length<4);
  const a=crossSL(net.wire,q,cursor),b=net.step();
  compareCrossing(a,b);assert(equalBits(q,net.bits));net.balance();
  rows.push({part:names[a.site],inlet:a.entrance==='S'?'Branch':'Blind',old:1-a.old,new:1-a.bit,out:a.out,next:a.next,poses:[...q].map(x=>1-x)});
  cursor=a.next;
 }
 const e=expected(value,op);assert.equal(cursor,e.exit);assert.equal(decode(q),e.value);
 calls+=rows.length;
 return {operation:op,before:value,after:e.value,exit:cursor,rows};
}
for(const s of schedules)for(let value=0;value<4;value++)for(const op of ['inc','dec']){
 const cfg=initial(value,op),q=cfg.initial.slice(),net=new OneBarrelNet(cfg.wire,q,cfg.entry,{...s,terminalCount:4});
 const result=request(net,q,cfg.entry,value,op);runs++;contacts+=net.contacts;
 if(s===schedules[0])examples.push(result);
}
let worked;
for(const s of schedules){
 const cfg=initial(1,'inc'),q=cfg.initial.slice(),net=new OneBarrelNet(cfg.wire,q,cfg.entry,{...s,terminalCount:4});
 const first=request(net,q,cfg.entry,1,'inc');
 // At a public normal exit, an external request enters a different input.
 // No data bits, pending helpers, wire or counters are modified.
 const snapshot=net.snapshot();net.externalLaunch(entries.dec);
 assert(equalBits(snapshot.bits,net.bits));assert(equalBits(snapshot.stages,net.stages));assert.equal(snapshot.debt,net.debt);assert.equal(snapshot.contacts,net.contacts);assert.deepEqual([...net.wire],wiring);
 const second=request(net,q,entries.dec,2,'dec');assert.equal(decode(q),1);runs++;contacts+=net.contacts;
 if(s===schedules[0])worked={first,second,contacts:net.contacts,debt:net.debt,baseCost:net.baseCost};
}
const receipt={wiring,entries,names,examples,worked,runs,calls,contacts,schedules:schedules.length,scope:'Exact ideal and conditional VTech-Net execution; no stock geometry or physics'};
if(process.argv.includes('--record'))writeFileSync(new URL('./bidirectional-two-bit-traces.json',import.meta.url),JSON.stringify(receipt,null,2)+'\n');
console.log(JSON.stringify({runs,calls,contacts,schedules:schedules.length}));
