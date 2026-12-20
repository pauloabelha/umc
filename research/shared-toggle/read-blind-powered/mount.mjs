const {ribbon}=await import(process.argv[3]==='A'?'./route-A.mjs':process.argv[3]==='B'?'./route-B.mjs':process.argv[3]==='C'?'./route-C.mjs':'./route.mjs');
import {wrap} from './run.mjs';
import {ferry} from './src/components/ferry.js';
import {makeExperiment} from './src/simulator/catalog.js';
import {yawVector,yawRotation,multiply} from './src/geometry/transforms.js';

const e=makeExperiment({component:'t-gate',initialState:'left'});
const source=wrap(e,true).bodies();
const yaw=Math.PI, origin=[-.004,0,.0855], q=yawRotation(yaw);
const place=p=>yawVector(p,yaw).map((v,i)=>v+origin[i]);
const mounted=ferry().physical('read-lift').bodies.map(b=>({...b,
  position:place(b.position),rotation:multiply(q,b.rotation),
  ...(b.drive?{drive:{...b.drive,position:place(b.drive.position),rotation:multiply(q,b.drive.rotation)}}:{})}));
const crest=place(ferry().ports.out.position);
const target=e.circuit.port('gate','in').position.map((v,i)=>i===2?v+.18:v);
const route=ribbon(crest,target);
console.log(JSON.stringify({source,mounted,crest,target,route,release:e.marble,origin,yaw},null,2));
