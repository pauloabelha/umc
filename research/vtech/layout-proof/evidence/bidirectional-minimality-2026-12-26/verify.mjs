import assert from 'node:assert/strict';
import {createHash} from 'node:crypto';
import {readFileSync} from 'node:fs';
import {crossSL} from '../../../papers/umc-course/engine/sl-network.mjs';
import {OneBarrelNet,compareCrossing,equalBits} from '../../../papers/umc-course/engine/one-barrel-net.mjs';
const pin={
 'sl-network.mjs':'ca5e8c4bd43fdffbeae4799439e4bd3259179c02',
 'one-barrel-net.mjs':'4c78b2d5bd2a6c39569b4ffca983e5623e4d7d34'
};
for(const [name,sha] of Object.entries(pin)){
 const d=readFileSync(new URL('../../../papers/umc-course/engine/'+name,import.meta.url));
 assert.equal(createHash('sha1').update('blob '+d.length+'\0').update(d).digest('hex'),sha);
}
// Exact binary pose witness selected by exhaustive enumeration.
// Native's q = 1 - pose and Branch output old q = new pose.
// Both terminal wrap conditions are intentionally UNOBSERVED.
const wire=Int32Array.of(3,-2,-2,0,0,-2);
const entry={inc:0,dec:2};
const pose=q=>1-q[0]+2*(1-q[1]);
const state=n=>Uint8Array.of(1-(n&1),1-(n>>1));
const schedules=[{priority:'control',idle:'hold'},{priority:'helper',idle:'drain'},...Array.from({length:100},(_,i)=>({priority:'random',idle:['hold','drain','random'][i%3],seed:i+1}))];
const words=['inc','dec','inc inc inc inc','dec dec dec dec','inc dec inc dec','dec inc dec inc','inc inc dec dec','dec dec inc inc'];
let runs=0,calls=0,contacts=0,debt=0,requests=0;const table=[];
for(const start of [0,1,2,3])for(const word of words)for(const schedule of schedules){
 const seq=word.split(' '),q=state(start),net=new OneBarrelNet(wire,q,entry[seq[0]],{...schedule,terminalCount:1});
 let value=start;
 for(let j=0;j<seq.length;j++){
  const op=seq[j];if(j){const prev=net.snapshot();net.externalLaunch(entry[op]);assert(equalBits(prev.bits,net.bits));assert(equalBits(prev.stages,net.stages));assert.equal(prev.debt,net.debt);}
  let cursor=entry[op];const crossed=[];
  while(cursor>=0){assert(crossed.length<3);const a=crossSL(wire,q,cursor);compareCrossing(a,net.step());assert(equalBits(q,net.bits));net.balance();crossed.push([a.site,a.entrance,a.out,pose(q)]);cursor=a.next;calls++;}
  assert.equal(cursor,-2);const target=(value+(op==='inc'?1:3))%4;assert.equal(pose(q),target);
  assert.equal(crossed.length,op==='inc'?(value%2?2:1):(value%2?3:2));
  if(seq.length===1&&schedule===schedules[0])table.push({value,op,after:target,crossed});
  value=target;requests++;
 }
 assert.equal(net.contacts+net.debt,net.baseCost);runs++;contacts+=net.contacts;debt+=net.debt;
}
const broken=wire.slice();broken[0]=-2;const q=state(1);let c=entry.inc;while(c>=0)c=crossSL(broken,q,c).next;assert.notEqual(pose(q),2);
console.log(JSON.stringify({wire:[...wire],entry,runs,requests,calls,contacts,debt,negativeControl:{input:1,observed:pose(q),expected:2},table,qualification:'ideal and conditional VTech-Net only; no wrap reporting; no stock physical claim'},null,2));
