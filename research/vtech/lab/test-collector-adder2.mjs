import assert from 'node:assert/strict';
import {createHash} from 'node:crypto';
import {makeCollectorAdder,collectorAdderResult} from './collector-adder-machine.mjs';
import {CollectorTrace} from './collector-trace.mjs';
import {deriveTwoBitPlan} from './derive-collector-adder2.mjs';
import plan from './collector-adder2-plan.json' with {type:'json'};
import {projectBoundScene} from './bound-scene.mjs';
import {stockAdderQualification} from './stock-adder-qualification.mjs';
assert.deepEqual(deriveTwoBitPlan(),plan);
let runs=0,visits=0,wheelVisits=0,max=0,boundaries=0;const covered=new Set(),signatures=new Map();
for(let rep=0;rep<10;rep++)for(let a=0;a<4;a++)for(let b=0;b<4;b++){
 const m=makeCollectorAdder(a,b,{plan,width:2}),trace=new CollectorTrace(2),hash=createHash('sha256'),parts=new Map(m.assembly.manifest.parts.map(p=>[p.id,p]));
 let event,n=0;while(m.assembly.cursor){
  const preview=m.assembly.peek();assert.equal(trace.length,n);
  event=m.assembly.step();assert.deepEqual(event,preview);
  const record=trace.append(event);assert.equal(record.visit,++n);
  covered.add(event.component);hash.update(JSON.stringify(event));
  if(parts.get(event.component).name==='FerryElevator')wheelVisits++;
  assert.ok(n<1000);
 }
 assert.equal(collectorAdderResult(m,event),a+b);
 assert.deepEqual(trace.snapshot().filter(r=>r.boundary).map(r=>r.boundary),[...Array.from({length:b},()=>['DEC complete','INC complete']).flat(),'DEC underflow / HALT']);
 const sig=hash.digest('hex'),key=a+','+b;if(rep===0)signatures.set(key,sig);else assert.equal(sig,signatures.get(key));
 runs++;visits+=n;max=Math.max(max,n);boundaries+=2*b+1;
}
assert.equal(covered.size,plan.placements.length);
for(let i=0;i<plan.wires.length;i++) assert.throws(()=>makeCollectorAdder(3,3,{width:2,plan:{...plan,wires:plan.wires.filter((_,j)=>i!==j)}}));
for(let i=0;i<plan.placements.length;i++) assert.throws(()=>makeCollectorAdder(3,3,{width:2,plan:{...plan,placements:plan.placements.map((r,j)=>j===i?{...r,position:r.position.map((v,k)=>v+(k===1?.06:0))}:r)}}));
const states=[makeCollectorAdder(0,0,{plan,width:2}),makeCollectorAdder(3,3,{plan,width:2})];const high=makeCollectorAdder(3,3,{plan,width:2});while(high.assembly.cursor)high.assembly.step();states.push(high);
const manifest=states[0].assembly.manifest,byId=new Map(manifest.parts.map(p=>[p.id,p])),unit=.03;
const mates=new Map(manifest.wires.map(w=>[[w.from.component,w.to.component].sort().join('/'),byId.get(w.from.component).ports[w.from.port].position.map(v=>Math.round(v/unit))]));
const occ=new Map();for(const m of states)for(const r of projectBoundScene(m.assembly,{unit}).records)for(const k of r.cells.keys()){if(!occ.has(k))occ.set(k,new Set());occ.get(k).add(r.id);}
let seams=0;for(const [k,owners] of occ)if(owners.size>1){const a=[...owners],q=k.split(',').map(Number);for(let i=0;i<a.length;i++)for(let j=i+1;j<a.length;j++){const near=mates.get([a[i],a[j]].sort().join('/'));assert.ok(near&&Math.max(...q.map((v,k)=>Math.abs(v-near[k])))<=2,'Nonlocal model overlap');seams++;}}
assert.equal(manifest.externalInputs.length,2);
const qual=stockAdderQualification(states[0].assembly);
console.log(JSON.stringify({runs,distinctInputs:signatures.size,visits,wheelVisits,max,boundaries,covered:covered.size,parts:plan.placements.length,mates:plan.wires.length,cutRejections:plan.wires.length,displacementRejections:plan.placements.length,unionCells:occ.size,matedSeamPairs:seams,unservedInlets:manifest.externalInputs,openConnectionFamilies:qual.openConnectionFamilies.length,stockFit:false,physicsTrials:0,repeatTraceExact:true}));
