import assert from 'node:assert/strict';
import {createHash} from 'node:crypto';
import {readFileSync} from 'node:fs';
import {crossSL} from '../../../papers/umc-course/engine/sl-network.mjs';
import {OneBarrelNet,compareCrossing,equalBits} from '../../../papers/umc-course/engine/one-barrel-net.mjs';
const pin={'sl-network.mjs':'ca5e8c4bd43fdffbeae4799439e4bd3259179c02','one-barrel-net.mjs':'4c78b2d5bd2a6c39569b4ffca983e5623e4d7d34'};
for(const [name,sha] of Object.entries(pin)){
 const d=readFileSync(new URL('../../../papers/umc-course/engine/'+name,import.meta.url));
 assert.equal(createHash('sha1').update('blob '+d.length+'\0').update(d).digest('hex'),sha);
}
const wire=Int32Array.of(4,2,-3,5,6,-2,7,0,6,1,4,-2), entry={inc:0,dec:2};
const encode=n=>Uint8Array.of(1-(n>>1),1-(n&1),1,1);
const poses=q=>[...q].reverse().map(x=>1-x).join('');
const decode=q=>{assert.equal(q[2],1);assert.equal(q[3],1);return 2*(1-q[0])+1-q[1]};
const policies=[{priority:'control',idle:'hold'},{priority:'helper',idle:'drain'},...Array.from({length:100},(_,i)=>({priority:'random',idle:['hold','drain','random'][i%3],seed:i+1}))];
const words=[];for(let n=1;n<=4;n++)for(let x=0;x<2**n;x++)words.push(Array.from({length:n},(_,i)=>x&(1<<i)?'dec':'inc'));
let runs=0,calls=0,requests=0,contacts=0,debt=0,underflows=0;const examples=[];
for(let n=0;n<4;n++)for(const w of words)for(const schedule of policies){
 const q=encode(n),net=new OneBarrelNet(wire,q,entry[w[0]],{...schedule,terminalCount:2});
 let value=n;
 for(let j=0;j<w.length;j++){
  const op=w[j];if(j){const before=net.snapshot();net.externalLaunch(entry[op]);assert(equalBits(net.bits,before.bits));assert(equalBits(net.stages,before.stages));assert.equal(net.debt,before.debt);}
  let c=entry[op],trace=[];
  while(c>=0){assert(trace.length<10);const a=crossSL(wire,q,c);compareCrossing(a,net.step());assert(equalBits(q,net.bits));net.balance();trace.push([a.site,a.entrance,a.out,poses(q)]);c=a.next;calls++;}
  const expected=op==='inc'?(value+1)%4:Math.max(value-1,0);const exit=op==='dec'&&value===0?-3:-2;
  assert.equal(c,exit);assert.equal(decode(q),expected);requests++;
  if(w.length===1&&schedule===policies[0])examples.push({before:value,op,after:expected,exit,trace});
  value=expected;
  if(exit===-3){underflows++;break;} // externalLaunch supports only normal exit; do not fabricate relaunch.
 }
 net.balance();runs++;contacts+=net.contacts;debt+=net.debt;
}
// A missing zero branch leaves the same data but the wrong continuation.
const broken=wire.slice();broken[2]=-2;const q=encode(0);let p=entry.dec;
while(p>=0)p=crossSL(broken,q,p).next;
assert.equal(p,-2);assert.equal(decode(q),0);
console.log(JSON.stringify({wire:[...wire],entry,runs,requests,calls,contacts,debt,zeroExits:underflows,examples,negativeControl:{brokenPort:'A.Blind',observed:p,required:-3},scope:'conditional discrete model; all sequences stop at first flag, no physical stock assembly'},null,2));
