import assert from 'node:assert/strict';
import {makeCollectorAdder,collectorAdderResult} from './collector-adder-machine.mjs';
import {projectBoundScene} from './bound-scene.mjs';
import placement from './collector-adder-plan.json' with {type:'json'};
let total=0,max=0,identity=null;
for(let a=0;a<8;a++)for(let b=0;b<8;b++){
 const m=makeCollectorAdder(a,b);
 const manifest=m.assembly.manifest,ids=manifest.parts.map(p=>p.id);
 if(identity===null)identity=ids;else assert.deepEqual(ids,identity);
 let e,n=0;
 do{e=m.assembly.step();assert.ok(++n<8000);if(e.next)assert.ok(manifest.parts.some(p=>p.id===e.next.component));}while(!e.halted);
 assert.equal(collectorAdderResult(m,e),a+b);
 total+=n;max=Math.max(max,n);
}
const m=makeCollectorAdder(7,7),scene=projectBoundScene(m.assembly,{unit:.06});
assert.deepEqual(scene.partIds,identity);
assert.equal(scene.records.length,placement.placements.length);
assert.ok(scene.latticeFaces.length&&scene.modelFaces.length);
const broken=structuredClone(placement);broken.wires.pop();
assert.throws(()=>makeCollectorAdder(1,1,{plan:broken}),/Missing|unaccounted/i);
const misplaced=structuredClone(placement);misplaced.placements.find(p=>p.recipe.kind==='route').position[0]+=.03;
assert.throws(()=>makeCollectorAdder(1,1,{plan:misplaced}),/port frames/i);
console.log(JSON.stringify({cases:64,parts:identity.length,wires:placement.wires.length,visits:total,maxVisits:max,occupied:scene.occupied,sharedCoarse:scene.shared,stockFit:false,supportCertified:false,clearanceCertified:false,negativeCut:'passed',negativeMisplacement:'passed'}));
