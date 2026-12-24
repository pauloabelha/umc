import assert from 'node:assert/strict';
import {makeCPU} from './bit-cpu.mjs';
import {lowerToLattice} from './vtech-layout.mjs';
import {compactLanes,verifyCompactPlan} from './compact-lane-experiment.mjs';
// Half-open padded intervals [minX,maxX+4): at equality a lane can be reused.
function witness(plan){
 const ints=plan.routes.map(r=>{const a=plan.ports[r.from].cell[0],b=plan.ports[r.to].cell[0];return {lo:Math.min(a,b),hi:Math.max(a,b)+4,lane:r.lane,id:r.id};});
 const events=ints.flatMap(e=>[[e.lo,1],[e.hi,-1]]).sort((a,b)=>a[0]-b[0]||a[1]-b[1]);
 let open=0,best=0,cut=0;for(const [x,delta] of events){open+=delta;if(open>best){best=open;cut=x;}}
 const at=ints.filter(e=>e.lo<=cut&&cut<e.hi);
 assert.equal(at.length,best);assert.equal(new Set(at.map(e=>e.lane)).size,best);
 assert.equal(best,plan.stats.lanes);
 return {cut,lowerBound:best,witnessRoutes:at.map(e=>e.id)};
}
for(const slots of [2,4,8,16]){
 const cpu=makeCPU({slots}),original=lowerToLattice(cpu);
 for(const order of ['original','rcm']){
  const p=compactLanes(cpu,{order});verifyCompactPlan(p,cpu);assert.deepEqual(p.routes.map(r=>[r.from,r.to]),original.routes.map(r=>[r.from,r.to]));
  console.log(JSON.stringify({slots,order,bounds:p.stats.bounds,routes:p.routes.length,...witness(p)}));
 }
}
