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
const baseline=cases.map(c=>run(wiring,c));
assert(baseline.every(r=>r.result==='pass'));
const baseCost=baseline.reduce((n,r)=>n+r.steps,0);
const observed=new Set(baseline.flatMap(r=>r.edges));
const results=[];
for(let i=0;i<wiring.length;i++)for(const target of dests){
 if(target===wiring[i])continue;
 const w=Int32Array.from(wiring);w[i]=target;
 const runs=cases.map(c=>run(w,c));
 const failing=runs.findIndex(r=>r.result!=='pass');
 results.push({edge:i,from:wiring[i],to:target,pass:failing<0,cost:failing<0?runs.reduce((n,r)=>n+r.steps,0):null,firstFailure:failing<0?null:{...cases[failing],...runs[failing]}});
}
assert.equal(results.length,270);
const passing=results.filter(r=>r.pass);
const changed=passing.filter(r=>observed.has(r.edge));
// Replay each counterexample at L1; a repeated ideal state establishes
// an ideal cycle, whereas native replay checks only its finite prefix.
const native={runs:0,crossings:0,contacts:0,debt:0};
for(const r of results.filter(r=>!r.pass)){
 const w=Int32Array.from(wiring);w[r.edge]=r.to;
 const c=r.firstFailure;
 for(const p of [{priority:'control',idle:'hold'},{priority:'helper',idle:'drain'},...Array.from({length:10},(_,i)=>({priority:'random',idle:['hold','drain','random'][i%3],seed:i+1}))]){
  const {initial:q,entry,terminalCount}=initial(c.value,c.op);
  const net=new OneBarrelNet(w,q,entry,{...p,terminalCount});let cursor=entry;
  for(const [port,before,next,after] of c.trace){
   assert.equal(cursor,port);assert.equal(q.join(''),before);
   const a=crossSL(w,q,cursor);compareCrossing(a,net.step());assert(equalBits(q,net.bits));net.balance();
   cursor=a.next;assert.equal(cursor,next);assert.equal(q.join(''),after);
  }
  native.runs++;native.crossings+=c.trace.length;native.contacts+=net.contacts;native.debt+=net.debt;
 }
}
console.log(JSON.stringify({names,baseline:{cost:baseCost,steps:baseline.map(r=>r.steps),observed:[...observed].sort((a,b)=>a-b)},cases,results,passing:passing.length,changed,native},null,2));
