import assert from 'node:assert/strict';
import {createHash} from 'node:crypto';
import {readFileSync} from 'node:fs';
import {crossSL} from '../../../papers/umc-course/engine/sl-network.mjs';
import {OneBarrelNet,compareCrossing,equalBits} from '../../../papers/umc-course/engine/one-barrel-net.mjs';
import {initial,expected,wiring} from '../../../papers/umc-course/primitives/fixed-wiring-six.mjs';

const root='../../../papers/umc-course/';
for(const [path,sha] of Object.entries({
 'engine/sl-network.mjs':'ca5e8c4bd43fdffbeae4799439e4bd3259179c02',
 'engine/one-barrel-net.mjs':'4c78b2d5bd2a6c39569b4ffca983e5623e4d7d34',
 'primitives/fixed-wiring-six.mjs':'05d47cc5446db97e2b3a363146ab99eba4b10610'
})){
 const b=readFileSync(new URL(root+path,import.meta.url));
 assert.equal(createHash('sha1').update('blob '+b.length+'\0').update(b).digest('hex'),sha);
}
assert.deepEqual(wiring,[7,-2,2,-5,5,0,9,-2,6,-5,11,4,-3,3,10,-4,11,8]);
const pose=q=>q.reduce((s,b,k)=>s+(1-b)*2**k,0);
const policies=[{priority:'control',idle:'hold'},{priority:'helper',idle:'drain'},...Array.from({length:100},(_,i)=>({priority:'random',idle:['hold','drain','random'][i%3],seed:i+1}))];
const snapshots=[],groups=new Map();
const stats={runs:0,crossings:0,contacts:0,debt:0};
for(const op of ['inc','decjz'])for(let value=0;value<4;value++)for(const policy of policies){
 const {wire,initial:q,entry,terminalCount}=initial(value,op);
 const net=new OneBarrelNet(wire,q,entry,{...policy,terminalCount});
 let cursor=entry,k=0;const trace=[];
 while(cursor>=0){
  assert(k<16);trace.push({op,value,k,port:cursor,pose:pose(q)});
  const a=crossSL(wire,q,cursor);
  compareCrossing(a,net.step());assert(equalBits(q,net.bits));net.balance();
  cursor=a.next;k++;
 }
 assert.equal(cursor,expected(value,op).exit);
 if(policy===policies[0])for(const s of trace){
  const record={...s,out:cursor};snapshots.push(record);
  const key=[s.pose%16,s.port].join(':');const g=groups.get(key)||[];
  g.push(record);groups.set(key,g);
 }
 stats.runs++;stats.crossings+=k;stats.contacts+=net.contacts;stats.debt+=net.debt;
}
const collisionGroups=[...groups].filter(([,xs])=>new Set(xs.map(s=>s.out)).size>1);
for(const marker of [16,32])for(const [,xs] of groups)for(const b of [0,1]){
 assert(new Set(xs.filter(s=>Number(Boolean(s.pose&marker))===b).map(s=>s.out)).size<=1);
}
assert.equal(snapshots.length,36);assert.equal(groups.size,30);assert.equal(collisionGroups.length,6);
const meeting=collisionGroups.find(([key])=>key==='0:9')[1];
assert.deepEqual(meeting,[{op:'inc',value:3,k:4,port:9,pose:0,out:-3},{op:'decjz',value:0,k:10,port:9,pose:48,out:-4}]);
console.log(JSON.stringify({stats,uniqueReducedViews:groups.size,snapshots,collisionGroups,eitherMarkerSuffices:true},null,2));
