import assert from 'node:assert/strict';
import {performance} from 'node:perf_hooks';
import {rfDecjz} from '../../booklet/library/rf-bit.mjs';
import {initPhysics} from '../../m56/physics.mjs';
import {createWorld} from '../../booklet/shared-physics/components.mjs';
import {confluence} from '../../booklet/joint-room/confluence.mjs';
import {cubeWheel} from '../../booklet/compact/wheel.mjs';
import {cycleLiftBound,liftPlan} from '../../../../../src/mechanics/height-plan.js';
import {createBatch} from '../../../../../src/mechanics/batch.js';
const root=rfDecjz('0110');
await initPhysics();const world=createWorld();
let points;
try{
  // Mounts mutate one world, so they must be serialized. The independent
  // height-search candidates below can be parallelized safely.
  const a=await root.children[0].mountInto(world,{origin:[0,0,0]});
  const b=await root.children[1].mountInto(world,{origin:[8,0,0]});
  points={A:a.ports,B:b.ports,M:Object.fromEntries(Object.entries(confluence({span:.36,length:.75,drop:.045,trim:false,reverse:true}).ports).map(([k,v])=>[k,v.position]))};
}finally{world.free()}
// Height of a modeled three-level elevator, not of a stock part.
const wheel=cubeWheel({trim:true}),liftHeight=wheel.ports.out.position[1]-wheel.ports.in.position[1];
const port=socket=>{const [component,name]=socket.split('.');return {component,height:points[component][name][1]}};
const edges=root.wires.filter(w=>!w.from.startsWith(root.id+'.')&&!w.to.startsWith(root.id+'.')).map(w=>({id:w.from+'→'+w.to,from:port(w.from),to:port(w.to)}));
const cycle1=edges.filter(e=>e.from.component==='B'&&e.to.component==='B');
const cycle2=[edges.find(e=>e.id==='A.R1→M.left'),edges.find(e=>e.id==='M.out→A.FLIP')];
const reserves=[0,.025,.05];
const lower=reserves.map(reserve=>({reserve,lifts:cycleLiftBound(cycle1,{liftHeight,minDrop:.005,reserve}).lifts+cycleLiftBound(cycle2,{liftHeight,minDrop:.005,reserve}).lifts}));
const candidates=[];
for(const reserve of reserves)for(let b=-600;b<=600;b+=10)for(let m=-600;m<=600;m+=10)candidates.push({b:b/1000,m:m/1000,reserve});
const model=new URL('./worker-model.mjs',import.meta.url), config={edges,liftHeight};
async function run(workers){
  const start=performance.now(),batch=await createBatch(model,{workers,chunkSize:256,config});
  let results,ms;
  try{const s=performance.now();results=await batch.map(candidates);ms=performance.now()-s}
  finally{await batch.close()}
  return {results,ms,totalMs:performance.now()-start};
}
const a=await run(0),b=await run(4);
assert.deepEqual(a.results,b.results);
const best=reserves.map(reserve=>{
 const subset=a.results.filter(r=>r.reserve===reserve);
 const min=Math.min(...subset.map(r=>r.total));
 const winners=subset.filter(r=>r.total===min);
 const most=winners.reduce((z,x)=>x.minSlack>z.minSlack?x:z);
 assert.equal(min,lower.find(r=>r.reserve===reserve).lifts,'Grid failed to attain lower bound');
 return {reserve,min,plateau:winners.length,best:most,rows:liftPlan(edges,{A:0,B:most.b,M:most.m},{liftHeight,minDrop:.005,reserve}).rows};
});
console.log(JSON.stringify({points,liftHeight,edges,lower,candidates:candidates.length,best,timings:{sequentialMs:a.ms,fourWorkersMs:b.ms,sequentialTotalMs:a.totalMs,fourWorkersTotalMs:b.totalMs}},null,2));
