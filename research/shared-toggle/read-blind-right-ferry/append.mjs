import {readFileSync} from 'node:fs';
import {ferry} from './src/components/ferry.js';
import {yawVector,yawRotation,multiply} from './src/geometry/transforms.js';
const upstream=JSON.parse(readFileSync(process.argv[2],'utf8'));
const archive=JSON.parse(readFileSync(process.argv[3],'utf8'));
const yaw=-Math.PI/2;
const anchor=[-.24650942409038544+.63501885,-.11726332096338272,.48];
if(JSON.stringify(anchor)!==JSON.stringify(archive.origins.right)||yaw!==archive.yaw)
  throw Error('Archived pose did not match');
const q=yawRotation(yaw), place=p=>yawVector(p,yaw).map((v,i)=>v+anchor[i]);
const definition=ferry();
const newBodies=definition.physical('dock-right').bodies.map(b=>({...b,position:place(b.position),rotation:multiply(q,b.rotation),
  ...(b.drive?{drive:{...b.drive,position:place(b.drive.position),rotation:multiply(q,b.drive.rotation)}}:{})}));
console.log(JSON.stringify({...upstream,extended:[...upstream.mounted,...newBodies],newBodies,
  terminal:place(definition.ports.out.position),anchor,secondYaw:yaw},null,2));
