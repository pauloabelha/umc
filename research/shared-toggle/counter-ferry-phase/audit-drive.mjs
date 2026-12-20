import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {ferry} from '../../../src/components/ferry.js';
import {Circuit} from '../../../src/circuit.js';
import {drivePose} from '../../../src/geometry/transforms.js';
import {fixedPhaseWorld} from './drive-phase.mjs';
const rows=JSON.parse(readFileSync(new URL('./cases.json',import.meta.url),'utf8'));
const ids=['lift','lift2','lift3','lift4'];
const circuit=new Circuit(ids.map((id,i)=>ferry().instantiate(id,{yaw:Math.PI,position:[-i,0,0]})));
const original=circuit.bodies(), difference=(a,b)=>Math.max(...a.map((x,j)=>Math.abs(x-b[j])));
let checked=0,max=0;
for(const {phaseSeconds} of rows){
  const parts=fixedPhaseWorld(c=>c.bodies(),phaseSeconds)(circuit,{});
  assert.equal(parts.length,original.length);
  for(const [j,body] of parts.entries()){
    const prior=original[j];
    if(!prior.drive){assert.deepEqual(body,prior);continue;}
    const idx=ids.indexOf(body.id.split('/')[0]), phase=phaseSeconds[idx];
    assert.equal(difference(body.rotation,body.drive.rotation),0);
    assert.deepEqual({...body,rotation:null,drive:{...body.drive,rotation:null}},
      {...prior,rotation:null,drive:{...prior.drive,rotation:null}});
    for(const t of [0,1/960,.5,8,175.92]){
      const delta=difference(drivePose(body.drive,t).rotation,drivePose(prior.drive,t+phase).rotation);
      max=Math.max(max,delta);
      assert.ok(delta<5e-14);
      checked++;
    }
  }
}
console.log(JSON.stringify({matrixRows:rows.length,checkedDrivePoses:checked,maxComponentDifference:max,
  unchangedFixedBodies:true,unchangedRotatingPartsExceptPhase:true}));
