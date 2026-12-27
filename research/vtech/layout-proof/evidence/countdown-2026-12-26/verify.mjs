import assert from 'node:assert/strict';
import {createHash} from 'node:crypto';
import {readFileSync} from 'node:fs';
import {crossSL} from '../../../papers/umc-course/engine/sl-network.mjs';
import {OneBarrelNet,compareCrossing,equalBits} from '../../../papers/umc-course/engine/one-barrel-net.mjs';
const pin={'sl-network.mjs':'ca5e8c4bd43fdffbeae4799439e4bd3259179c02','one-barrel-net.mjs':'4c78b2d5bd2a6c39569b4ffca983e5623e4d7d34'};
for(const [name,sha] of Object.entries(pin)){
 const b=readFileSync(new URL('../../../papers/umc-course/engine/'+name,import.meta.url));
 assert.equal(createHash('sha1').update('blob '+b.length+'\0').update(b).digest('hex'),sha);
}
// Derived from guarded-decjz: both Normal outlets route to B.Branch.
// The sabotage rewires only A.Blind (the Zero outlet).
const good=Int32Array.of(4,2,-3,5,6,2,7,0,6,1,4,2),bad=good.slice();bad[2]=2;
const encode=n=>Uint8Array.of(1-(n>>1),1-(n&1),1,1);
const pose=q=>[...q].reverse().map(x=>1-x).join('');
const costs=[8,13,19,24];
const returns=[[],[5],[6,11],[5,11,16]];
const policies=[{priority:'control',idle:'hold'},{priority:'helper',idle:'drain'},...Array.from({length:100},(_,i)=>({priority:'random',idle:['hold','drain','random'][i%3],seed:i+1}))];
const results={};
for(const [label,wire] of [['good',good],['broken',bad]]){
 const stats={runs:0,crossings:0,contacts:0,debt:0,examples:[]};
 for(let n=0;n<4;n++)for(const policy of policies){
  const q=encode(n),net=new OneBarrelNet(wire,q,2,{...policy,terminalCount:2});
  let cursor=2,k=0;const boundaries=[],trace=[];
  const max=costs[n]+(label==='broken'?8:0);
  for(;k<max;k++){
   assert(cursor>=0);
   const a=crossSL(wire,q,cursor);compareCrossing(a,net.step());assert(equalBits(q,net.bits));net.balance();cursor=a.next;
   trace.push({crossing:k+1,port:a.next,pose:pose(q)});
   if(cursor===2&&q[2]===1&&q[3]===1)boundaries.push(k+1);
  }
  assert.equal(pose(q),'0000');
  if(label==='good'){assert.equal(cursor,-3);assert.deepEqual(boundaries,returns[n]);}
  else {
   assert.equal(cursor,2);
   const prefix=costs[n]-8;
   for(const k of [prefix,costs[n],costs[n]+8]){
    if(k===0){assert.equal(n,0);continue;}
    assert.deepEqual(trace[k-1],{crossing:k,port:2,pose:'0000'});
   }
  }
  if(policy===policies[0])stats.examples.push({n,boundaries,trace});
  stats.runs++;stats.crossings+=k;stats.contacts+=net.contacts;stats.debt+=net.debt;
 }
 results[label]=stats;
}
console.log(JSON.stringify(results,null,2));
