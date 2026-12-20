import {ferry} from './src/components/ferry.js';
import {yawVector,yawRotation,multiply} from './src/geometry/transforms.js';
const a=[-.24650942409038544,-.11726332096338272,.48], b=[-.25024517500400545,-.05764285488009453,.6598314750194549], yaw=-Math.PI/2;
const mount=(origin,id)=>ferry().physical(id).bodies.filter(x=>x.motion==='fixed').map(x=>({...x,position:yawVector(x.position,yaw).map((v,i)=>v+origin[i]),rotation:multiply(yawRotation(yaw),x.rotation)}));
const dot=(a,b)=>a.reduce((s,v,i)=>s+v*b[i],0);
const cross=([a,b,c],[x,y,z])=>[b*z-c*y,c*x-a*z,a*y-b*x];
const basis=q=>[0,1,2].map(i=>{
 const t=[0,0,0,0]; t[i]=1;
 return multiply(multiply(q,t),q.map((v,j)=>j===3?v:-v)).slice(0,3);
});

import {vertices,faces} from './bridge.mjs';
const b2=[b[0],b[1],.681], sub=(a,b)=>a.map((v,i)=>v-b[i]);
const axes=faces.map(([a,b,c])=>cross(sub(vertices[b],vertices[a]),sub(vertices[c],vertices[a])));
const edges=faces.flatMap(f=>f.map((q,i)=>sub(vertices[q],vertices[f[(i+1)%4]])));
function gap(x){
 const u=basis(x.rotation), nns=u.concat(axes,edges.flatMap(e=>u.map(k=>cross(e,k))));
 const rad=(n)=>u.reduce((s,d,i)=>s+x.shape.size[i]*Math.abs(dot(d,n))/2,0);
 return Math.max(...nns.filter(n=>Math.hypot(...n)>1e-10).map(n=>{
  const a=Math.hypot(...n);n=n.map(v=>v/a); const p=vertices.map(v=>dot(v,n)),c=dot(x.position,n),r=rad(n);
  return Math.max(c-r-Math.max(...p),Math.min(...p)-c-r);
 }))*1000;
}
const fixed=[...mount(a,'first'),...mount(b2,'second')].map(x=>({id:x.id,gapMM:gap(x)}));
const z=vertices.map(x=>x[2]);
const rot=ferry().physical('rotor').bodies.find(x=>x.motion==='kinematic');
const r=Math.max(...rot.shape.children.map(x=>Math.hypot(...x.position)+Math.hypot(...x.shape.size)/2));
const anchor=yawVector(rot.position,yaw)[2];
const swept=[(Math.min(...z)-(a[2]+anchor+r))*1000,(b2[2]+anchor-r-Math.max(...z))*1000];
console.log(JSON.stringify({fixed,swept,pass:fixed.every(x=>x.gapMM>=-.001)&&swept.every(x=>x>0)},null,2));
// Supplemental observer-only certificate; does not replace the frozen gate.
if(rot.drive.kind!=='rotation'||JSON.stringify(rot.drive.position)!==JSON.stringify(rot.position)||JSON.stringify(rot.drive.rotation)!==JSON.stringify(rot.rotation)) throw Error('drive/shape pose mismatch');
const qr=multiply(yawRotation(yaw),rot.rotation), az=basis(qr).map(axis=>axis[2]);
let lower=Infinity,upper=-Infinity;
for(const child of rot.shape.children){
 const u=basis(child.rotation);
 for(const i of [-1,1])for(const j of [-1,1])for(const k of [-1,1]){
  const signs=[i,j,k],p=child.position.map((v,d)=>v+u.reduce((w,axis,l)=>w+axis[d]*signs[l]*child.shape.size[l]/2,0));
  const phaseIndependent=anchor+az[1]*p[1];
  const excursion=Math.hypot(az[0],az[2])*Math.hypot(p[0],p[2]);
  lower=Math.min(lower,phaseIndependent-excursion);
  upper=Math.max(upper,phaseIndependent+excursion);
 }
}
console.error(JSON.stringify({allPhaseZIntervalMM:[lower*1000,upper*1000],trueSeparationsMM:[(Math.min(...z)-a[2]-upper)*1000,(b2[2]+lower-Math.max(...z))*1000]},null,2));
