import assert from 'node:assert/strict';
import {createHash} from 'node:crypto';
import {readFileSync} from 'node:fs';
import {crossSL} from '../../../papers/umc-course/engine/sl-network.mjs';
import {OneBarrelNet,compareCrossing,equalBits} from '../../../papers/umc-course/engine/one-barrel-net.mjs';
import {initial,expected,wiring,decode,names} from '../../../papers/umc-course/primitives/fixed-wiring-six.mjs';
const root='../../../papers/umc-course/';
for(const [path,sha] of Object.entries({
 'engine/sl-network.mjs':'ca5e8c4bd43fdffbeae4799439e4bd3259179c02',
 'engine/one-barrel-net.mjs':'4c78b2d5bd2a6c39569b4ffca983e5623e4d7d34',
 'primitives/fixed-wiring-six.mjs':'05d47cc5446db97e2b3a363146ab99eba4b10610'
})){
 const b=readFileSync(new URL(root+path,import.meta.url));
 assert.equal(createHash('sha1').update('blob '+b.length+'\0').update(b).digest('hex'),sha);
}
const cases=['inc','decjz'].flatMap(op=>Array.from({length:4},(_,value)=>({op,value})));
const dests=[-5,-4,-3,-2,...Array.from({length:12},(_,i)=>i)];
// Every transition is executed on the actual engine. Detect repeated full state,
 // not a heuristic fuel cutoff. A successful boundary must restore all six bits.
function run(w,{value,op}){
 const {initial:q,entry}=initial(value,op);
 const seen=new Set(),edges=[],trace=[];
 let cursor=entry;
 while(cursor>=0){
  const key=q.join('')+':'+cursor;
  if(seen.has(key))return {result:'cycle',steps:edges.length,trace};
  seen.add(key);
  const old=q.join('');
  const e=crossSL(w,q,cursor);
  edges.push(3*e.site+e.out);
  trace.push([cursor,old,e.next,q.join('')]);
  cursor=e.next;
 }
 const spec=expected(value,op);
 const correct=initial(spec.value,op).initial;
 return {result:cursor!==spec.exit?'wrong exit':!equalBits(q,correct)?'wrong retained state':'pass',steps:edges.length,edges,trace,exit:cursor,retained:q.join('')};
}
// Protocol: enumerate every board at Hamming distance exactly 2. Keep both
// entries, four distinct terminals and full canonical six-bit state fixed.
// Compare eight first exits; no hidden reset. Cost = total crossings across
// the eight equally weighted requests, secondarily worst-request crossings.
const baseline=cases.map(c=>run(wiring,c));
assert(baseline.every(r=>r.result==='pass'));
const cost=rs=>({total:rs.reduce((a,r)=>a+r.steps,0),max:Math.max(...rs.map(r=>r.steps)),steps:rs.map(r=>r.steps)});
const pass=[],failures={},witnesses=new Map(),baseCost=cost(baseline);
let tested=0;
for(let i=0;i<wiring.length;i++)for(let j=i+1;j<wiring.length;j++)
 for(const a of dests)for(const b of dests){
  if(a===wiring[i]||b===wiring[j])continue;
  const w=Int32Array.from(wiring);w[i]=a;w[j]=b;tested++;
  const runs=cases.map(c=>run(w,c));
  const fail=runs.findIndex(r=>r.result!=='pass');
  if(fail>=0){const key=runs[fail].result;failures[key]=(failures[key]||0)+1;const pair=i+':'+j;if(!witnesses.has(pair))witnesses.set(pair,{wiring:[...w],request:cases[fail],failure:runs[fail]});continue;}
  pass.push({edits:[[i,a],[j,b]],wiring:[...w],cost:cost(runs)});
 }
assert.equal(tested,34425);
pass.sort((a,b)=>a.cost.total-b.cost.total||a.cost.max-b.cost.max);
const native={runs:0,crossings:0,contacts:0,debt:0};
for(const r of pass){
 const w=Int32Array.from(r.wiring);
 for(const c of cases)for(const p of [{priority:'control',idle:'hold'},{priority:'helper',idle:'drain'},...Array.from({length:10},(_,i)=>({priority:'random',idle:['hold','drain','random'][i%3],seed:i+1}))]){
  const {initial:q,entry,terminalCount}=initial(c.value,c.op);
  const net=new OneBarrelNet(w,q,entry,{...p,terminalCount});
  let cursor=entry,steps=0;
  while(cursor>=0){const a=crossSL(w,q,cursor);compareCrossing(a,net.step());assert(equalBits(q,net.bits));net.balance();cursor=a.next;steps++;assert(steps<=768);}
  const spec=expected(c.value,c.op);assert.equal(cursor,spec.exit);assert.equal(decode(q),spec.value);
  native.runs++;native.crossings+=steps;native.contacts+=net.contacts;native.debt+=net.debt;
 }
}
// Sample one failing wiring per pair of edge indices, and replay its full
// first witness on the native backend under two fixed and ten seeded schedules.
const nativeFailures={runs:0,crossings:0,contacts:0,debt:0};
for(const {wiring:w,request:c,failure:f} of witnesses.values()){
 for(const p of [{priority:'control',idle:'hold'},{priority:'helper',idle:'drain'},...Array.from({length:10},(_,i)=>({priority:'random',idle:['hold','drain','random'][i%3],seed:i+1}))]){
  const {initial:q,entry,terminalCount}=initial(c.value,c.op);
  const net=new OneBarrelNet(Int32Array.from(w),q,entry,{...p,terminalCount});let cursor=entry;
  for(const [port,before,next,after] of f.trace){
   assert.equal(cursor,port); assert.equal(q.join(''),before);
   const a=crossSL(w,q,cursor);compareCrossing(a,net.step());assert(equalBits(q,net.bits));net.balance();
   cursor=a.next;assert.equal(cursor,next);assert.equal(q.join(''),after);
  }
  nativeFailures.runs++;nativeFailures.crossings+=f.trace.length;nativeFailures.contacts+=net.contacts;nativeFailures.debt+=net.debt;
 }
}
console.log(JSON.stringify({tested,baseline:baseCost,failures,pass,native,nativeFailures,witnesses:[...witnesses]},null,2));
