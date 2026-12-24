import assert from 'node:assert/strict';
import {makeCPU} from './bit-cpu.mjs';
import {lowerToLattice} from './vtech-layout.mjs';
import {compactLanes,verifyCompactPlan,segmentsIntersect} from './compact-lane-experiment.mjs';
const seg=(from,to)=>({from,to,steps:Math.max(...from.map((v,i)=>Math.abs(v-to[i])))});
assert.equal(segmentsIntersect(seg([0,0,0],[4,0,0]),seg([2,-2,0],[2,2,0])),true);
assert.equal(segmentsIntersect(seg([0,0,0],[4,0,0]),seg([2,-2,1],[2,2,1])),false);
assert.equal(segmentsIntersect(seg([0,0,0],[4,4,0]),seg([0,3,0],[3,0,0])),true); // half-cell intersection
assert.equal(segmentsIntersect(seg([0,0,0],[4,0,0]),seg([5,0,0],[7,0,0])),false);
assert.equal(segmentsIntersect(seg([0,0,0],[4,0,0]),seg([2,0,0],[6,0,0])),true);
for(const slots of [2,4,8]){
 const cpu=makeCPU({slots}),orig=lowerToLattice(cpu),results={baseline:orig.stats};
 for(const order of ['original','rcm']){
  const p=compactLanes(cpu,{order});assert.equal(p.physicalReady,false);assert.deepEqual(p.modules.map(m=>[m.id,m.inputs,m.outputs]),orig.modules.map(m=>[m.id,m.inputs,m.outputs]));assert.deepEqual(p.routes.map(r=>[r.from,r.to]),orig.routes.map(r=>[r.from,r.to]));const checks=verifyCompactPlan(p,cpu,{pairwise:true});
  const bad=structuredClone(p);bad.routes[0].segments[1].to[1]++;assert.throws(()=>verifyCompactPlan(bad,cpu));
  // A second mutation swaps an actual destination.
  const bad2=structuredClone(p);bad2.routes[0].to=bad2.routes[1].to;assert.throws(()=>verifyCompactPlan(bad2,cpu));
  results[order]={...p.stats,checks};
 }
 console.log(JSON.stringify({slots,...results}));
}
