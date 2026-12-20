import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {join} from 'node:path';
import {gunzipSync} from 'node:zlib';
import {makeExperiment} from '../../../src/simulator/catalog.js';

const root=process.argv[2], out=process.argv[3], bench=join(root,'research/shared-toggle');
const json=p=>JSON.parse(readFileSync(p));
const historical=JSON.parse(gunzipSync(readFileSync(join(bench,'blind-collector-next/downhill.json.gz'))));
const oldBlinds=json(join(bench,'mirrored-return/receipts.json'));
const spinless=json=>JSON.parse(JSON.stringify(json,(key,value)=>key==='angularVelocity'?undefined:value));
const reads=json(join(out,'read.json')), blinds=json(join(out,'blind.json'));
assert.equal(reads.length,2);
for(const {initial,final,result,pass} of reads){
  assert.equal(pass,true);
  const old=historical.rows.find(r=>r.initial===initial&&r.coupled&&r.word==='RRRRRRRR'&&r.n===0);
  assert.deepEqual(spinless(final),old.final);
  // This checkout adds observer-only portCellFace since the archived run.
  // Check that new field against the actual outlet declaration, then
  // reproduce all historical snapshots and measurements exactly.
  const {portCellFace,...checkpoint}=result;
  assert.deepEqual(portCellFace,{cell:result.output==='left'?[0,0,1]:[2,0,1],
    face:result.output==='left'?'west':'east'});
  assert.deepEqual(spinless(checkpoint),old.result);
}
assert.deepEqual(spinless(blinds),oldBlinds);
const {circuit,marble}=makeExperiment({component:'t-gate',initialState:'left'});
const datum=circuit.port('gate','in').position[1], radius=marble.radius, grav=9.81;
const floor=circuit.bodies().find(b=>b.id==='gate/in-floor');
const [qx,qy,qz,qw]=floor.rotation;
assert(qy===0&&qz===0);
const ny=1-2*qx*qx,nz=2*qx*qw;
const deck=floor.position[1]+(floor.shape.size[1]/2+radius-nz*(marble.position[2]-floor.position[2]))/ny;
assert.equal(datum,.060);
assert(deck>datum);
const norm2=v=>v.reduce((s,x)=>s+x*x,0);
function ceiling(snapshot){
  assert(snapshot.angularVelocity?.length===3);
  const [,height]=snapshot.position;
  const translationHead=norm2(snapshot.velocity)/(2*grav);
  // Ring-enclosing inertia envelope: I/m<=r², looser than solid ball 2r²/5.
  const spinHeadUpper=radius**2*norm2(snapshot.angularVelocity)/(2*grav);
  const ceiling=height+translationHead+spinHeadUpper;
  return {time:snapshot.time,id:snapshot.id,position:snapshot.position,
    velocity:snapshot.velocity,angularVelocity:snapshot.angularVelocity,hinges:snapshot.mechanisms,
    heightM:height,translationHeadM:translationHead,spinHeadUpperM:spinHeadUpper,maximumHeightM:ceiling,
    deficitToPortM:datum-ceiling,deficitToDeckM:deck-ceiling,canReachPortUnderPassiveEnergyBound:ceiling>=datum};
}
const readToBlind=reads.map(r=>({initial:r.initial,oldBranch:r.result.output,retained:r.newState,
  physicalHingeContacts:r.latchHits,outlet:ceiling(r.final)}));
const blindToReader=blinds.entries.map(e=>({initial:e.initial,ferriesInstalled:e.installed,
  intendedRotorContact:e.rotor?.time??null,firstBlindExit:ceiling(e.mouth),
  firstFerryCrest:e.out?ceiling(e.out):null,contacts:e.hits}));
assert(blindToReader.filter(a=>a.ferriesInstalled).every(a=>a.firstFerryCrest&&a.intendedRotorContact));
assert(blindToReader.filter(a=>!a.ferriesInstalled).every(a=>!a.firstFerryCrest&&!a.intendedRotorContact));
console.log(JSON.stringify({energyAssumptions:{grav,radius,declaredPortDatumM:datum,
  sameEntryDeckTangentHeightM:deck,massKg:marble.mass,noPositiveWorkPastObservation:true},baselineExact:true,
  readToBlind,blindToReader},null,2));
