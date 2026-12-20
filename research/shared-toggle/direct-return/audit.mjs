import fs from 'node:fs';
import assert from 'node:assert/strict';
import {makeExperiment} from './src/simulator/catalog.js';
const observed=JSON.parse(fs.readFileSync(process.argv[2],'utf8'));
const original=JSON.parse(fs.readFileSync(process.argv[3],'utf8'));
assert.deepEqual(JSON.parse(JSON.stringify(observed,(key,v)=>key==='angular'?undefined:v)),original);
const {circuit,marble}=makeExperiment({component:'t-gate',initialState:'left'});
const floor=circuit.bodies().find(b=>b.id==='gate/in-floor');
const [qx,qy,qz,qw]=floor.rotation;
assert.equal(qy,0);assert.equal(qz,0);
const cy=1-2*qx*qx, sz=2*qx*qw;
const ySurfaceMin=floor.position[1]+floor.shape.size[1]/2*cy-floor.shape.size[2]/2*Math.abs(sz);
const yReaderMin=ySurfaceMin+marble.radius*cy;
const g=9.81, sq=v=>v.reduce((s,x)=>s+x*x,0);
const loaded=observed.entries.find(x=>x.installed);
function evaluate(s) {
 const translationHead=sq(s.velocity)/(2*g);
 const spinHead=0.4*marble.radius**2*sq(s.angular)/(2*g);
 const maxCenterY=s.position[1]+translationHead+spinHead;
 return {y:s.position[1],translationHead,spinHead,maxCenterY,deficit:yReaderMin-maxCenterY};
}
console.log(JSON.stringify({archivedSnapshotMatch:true,mass:marble.mass,radius:marble.radius,ySurfaceMin,yReaderMin,blind:evaluate(loaded.mouth),singleFerry:evaluate(loaded.out)},null,2));
