// Conservative union of model-surface voxels over both retained gate poses.
// Adjacent parts may share voxels ONLY near a declared mated mouth. This
// does not imply zero continuous mesh overlap, marble swept clearance,
// load-bearing support, or stock measured connector compatibility.
import assert from 'node:assert/strict';
import {makeCollectorAdder} from './collector-adder-machine.mjs';
import {projectBoundScene} from './bound-scene.mjs';
import sourcePlan from './collector-source-pattern-early-increment-plan.json' with {type:'json'};
import {readFileSync} from 'node:fs';
const opts=process.env.PLAN?{plan:JSON.parse(readFileSync(process.env.PLAN,'utf8'))}:process.env.SOURCE_PATTERN==='1'?{plan:sourcePlan}:{};
const ready0=makeCollectorAdder(0,0,opts),ready1=makeCollectorAdder(7,7,opts),high=makeCollectorAdder(7,7,opts);
while(high.assembly.cursor)high.assembly.step();
assert.equal(high.assembly.state.s3,'right');
const variants=[ready0,ready1,high],unit=.03;
const parts=ready0.assembly.manifest.parts,ids=new Map(parts.map(p=>[p.id,p]));
const lifts=new Set(parts.filter(p=>p.name==='FerryElevator').map(p=>p.id));
const mates=new Map(ready0.assembly.manifest.wires.map(w=>[[w.from.component,w.to.component].sort().join('/'),ids.get(w.from.component).ports[w.from.port].position.map(v=>Math.round(v/unit))]));
for(const w of ready0.assembly.manifest.wires)assert.ok(!(lifts.has(w.from.component)&&lifts.has(w.to.component)),'Direct M09-to-M09 mate prohibited');
const mod=n=>((n%2)+2)%2;
let horizontal=0;
for(const p of parts)for(const f of Object.values(p.ports)){
 assert.ok(f.position.every(v=>Math.abs(v/unit-Math.round(v/unit))<1e-8));
 if(Math.abs(f.normal[1])>.9)continue;
 const [x,y,z]=f.position.map(v=>Math.round(v/unit));horizontal++;
 assert.equal(mod(y),0);
 if(Math.abs(f.normal[0])>.9)assert.ok(mod(x)===0&&mod(z)===1);
 else {assert.ok(Math.abs(f.normal[2])>.9);assert.ok(mod(x)===1&&mod(z)===0);}
}
const occ=new Map();
for(const m of variants)for(const r of projectBoundScene(m.assembly,{unit}).records)for(const k of r.cells.keys()){
 if(!occ.has(k))occ.set(k,new Set());occ.get(k).add(r.id);
}
const conflicts=[];let seam=0,unexpected=0,far=0,shared=0;for(const [k,ownerSet] of occ)if(ownerSet.size>1){shared++;const owners=[...ownerSet],q=k.split(',').map(Number);
 for(let i=0;i<owners.length;i++)for(let j=i+1;j<owners.length;j++){
  const p=mates.get([owners[i],owners[j]].sort().join('/'));
  if(!p){unexpected++;conflicts.push({pair:[owners[i],owners[j]],cell:q,kind:'nonmate'});}else if(Math.max(...q.map((v,i)=>Math.abs(v-p[i])))>2){far++;conflicts.push({pair:[owners[i],owners[j]],cell:q,kind:'far'});}else seam++;
 }}
console.log(JSON.stringify({parts:parts.length,modeledLifts:lifts.size,directLiftMates:0,gridFacePorts:horizontal,sampleStates:3,unionCells:occ.size,sharedCells:shared,matedSeamPairs:seam,nonmatingSharedPairs:unexpected,farSharedPairs:far,conflicts,stockFit:false,sweptClearanceCertified:false,supportCertified:false}));

assert.equal(unexpected,0);assert.equal(far,0);
