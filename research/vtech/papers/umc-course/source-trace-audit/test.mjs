import assert from 'node:assert/strict';
import fs from 'node:fs';
import {sourceTrace} from './reference.mjs';
import {checkTrace} from './checker.mjs';
import {compileMarbleCToMarbly,runMarbly,compileMarblyToUMC,runUMC,compareMarblyUMC} from '../engine/vertical-slices/harness.mjs';
const rows=[],witnesses=[];let sample;
for(const id of ['bit','loop','not','and','or','nand','if','adder','inc','decjz']){
 const lesson=(await import('../lessons/'+id+'.mjs')).default;
 let row={id,cases:0,events:0,guards:0,mutations:0,halts:0,instructions:0,ambiguous:0,stuttering:0,umcCrossings:0};
 for(const input of lesson.inputs){
  const src=lesson.source(input),ref=sourceTrace(src,lesson.arch),m=compileMarbleCToMarbly(src,lesson.arch),a=runMarbly(m),w=checkTrace(ref,m,a);
  assert.equal(a.final.data,lesson.expected(input));
  const u=compileMarblyToUMC(m),i=runUMC(u,{limit:1000000});
  compareMarblyUMC(m,a,u,i);
  const boundary=k=>k===0?0:i.boundaries[k-1].at;
  for(const e of w.events)e.umcRange=e.range.map(boundary);
  assert.equal(w.events[0].umcRange[0],0);
  assert.equal(w.events.at(-1).umcRange[1],i.events.length);
  for(let k=1;k<w.events.length;k++)assert.equal(w.events[k-1].umcRange[1],w.events[k].umcRange[0]);
  row.umcCrossings+=i.events.length;
  row.cases++;row.events+=w.events.length;row.instructions+=w.instructions;row.ambiguous+=Number(!w.unique);
  for(const e of w.events){row[e.kind+'s']++;row.stuttering+=Number(e.range[0]===e.range[1]);}
  witnesses.push({id,input,source:src,assembly:m.assembly,...w});if(id==='if'&&input[0]===1)sample={ref,m,a};
 }
 rows.push(row);console.log(row);
}
const {ref,m,a}=sample,defects=[];
function reject(label,r,p,t){assert.throws(()=>checkTrace(r,p,t));defects.push(label);}
const wrongOrigin={...m,origins:m.origins.map(()=>[])};reject('erase all source origins',ref,wrongOrigin,a);
const wrongBranch=structuredClone(ref);wrongBranch.events.find(e=>e.kind==='guard').decision=false;reject('false source branch receipt',wrongBranch,m,a);
const wrongState=structuredClone(a);wrongState.steps[0].data^=8;reject('unrelated frame bit injected',ref,m,wrongState);
const wrongPC=structuredClone(a);wrongPC.steps[0].pc=0;reject('wrong target PC',ref,m,wrongPC);
const wrongSpan=structuredClone(ref);wrongSpan.events.find(e=>e.kind==='mutation').span.start++;reject('wrong dynamic statement span',wrongSpan,m,a);
// An extra instruction cannot be hidden in a correct trace.
const extra=structuredClone(a);extra.steps.push(extra.final);reject('extra step after halt',ref,m,extra);
// Valid ISA executions with matching final output can still be dishonest.
const arch={dataBits:4,slots:8};
const frameSrc='bit a=0; bit frame=1; flip(a); halt();';
const frameRef=sourceTrace(frameSrc,arch),frameM=compileMarbleCToMarbly(frameSrc,arch);
const illegalFrame={...frameM,assembly:'I0: TGL 1,I1,I1\nI1: TGL 1,I2,I2\nI2: TGL 0,I3,I3\nI3: HALT',origins:[frameM.origins[0],frameM.origins[0],frameM.origins[0],frameM.origins[1]]};
const illegalFrameRun=runMarbly(illegalFrame);
assert.equal(illegalFrameRun.final.data,frameRef.final);reject('executable double frame flip with unchanged final output',frameRef,illegalFrame,illegalFrameRun);
const branchSrc='bit a=1; if(a){flip(a); flip(a);} halt();';
const branchRef=sourceTrace(branchSrc,arch),branchM=compileMarbleCToMarbly(branchSrc,arch);
const swapped={...branchM,assembly:branchM.assembly.replace(/TEST (\d+), I(\d+), I(\d+)/,'TEST $1, I$3, I$2')};
assert.notEqual(swapped.assembly,branchM.assembly);
const swappedRun=runMarbly(swapped);assert.equal(swappedRun.final.data,branchRef.final);
reject('executable swapped branch with unchanged final output',branchRef,swapped,swappedRun);
// Scope probes: a constant guard genuinely has zero instructions; a
// nonconstant guard optimized out because both continuations are identical
// needs a separate compiler equivalence witness, not a fabricated test.
const probes=[];
for(const [label,src,accept] of [
 ['constant guard stutters','bit a=1; if(1){flip(a);} halt();',true],
 ['no-op assignment reads without writes','bit a=1; a=1; halt();',true],
 ['merged identical continuations omit nonconstant guard','bit a=1; bit x=0; if(a){flip(x);} else {flip(x);} halt();',false]
]){
 const r=sourceTrace(src,arch),p=compileMarbleCToMarbly(src,arch),t=runMarbly(p);
 assert.equal(t.final.data,r.final);
 if(accept){const w=checkTrace(r,p,t);probes.push({label,accepted:true,events:w.events});}
 else{assert.throws(()=>checkTrace(r,p,t),/no matching source event guard/);probes.push({label,accepted:false,reason:'optimizer removes a logically redundant guard; separate equivalence witness required'});}
}
const totals=Object.fromEntries(Object.keys(rows[0]).filter(k=>k!=='id').map(k=>[k,rows.reduce((n,r)=>n+r[k],0)]));
assert.equal(totals.cases,70);assert.equal(totals.events,totals.guards+totals.mutations+totals.halts);
const out={scope:'bounded dynamic source-to-Marbly witnesses, shared parser, no general compiler theorem',totals,rows,defects,probes,witnesses};
fs.writeFileSync(new URL('./witnesses.json',import.meta.url),JSON.stringify(out,null,2)+'\n');console.log(JSON.stringify({totals,defects,probes:probes.map(({label,accepted})=>({label,accepted}))},null,2));
