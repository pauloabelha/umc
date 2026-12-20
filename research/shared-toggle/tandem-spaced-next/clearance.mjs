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
const extent=body=>{
 const p=yawVector(body.position,yaw);
 if(body.shape.kind==='box'){
  const axes=basis(multiply(yawRotation(yaw),body.rotation));
  const dz=axes.reduce((r,axis,i)=>r+body.shape.size[i]*Math.abs(axis[2])/2,0);
  return [p[2]-dz,p[2]+dz];
 }
 // Rotation preserves distance to the rotor center; bounding sphere is
 // valid for every phase, independently of the drive axis.
 const r=Math.max(...body.shape.children.map(child=>Math.hypot(...child.position)+Math.hypot(...child.shape.size)/2));
 return [p[2]-r,p[2]+r];
};
const intervals=ferry().physical('shape').bodies.map(x=>({id:x.id,z:extent(x)}));
const maxZ=Math.max(...intervals.map(x=>x.z[1])),minZ=Math.min(...intervals.map(x=>x.z[0]));
const fitted=[b[0],b[1],Math.ceil((a[2]+maxZ-minZ+.00201)*1000)/1000];
console.log(JSON.stringify({a,fitted,yaw,minZ,maxZ,translationMM:(fitted[2]-b[2])*1000,clearanceMM:(fitted[2]+minZ-a[2]-maxZ)*1000,intervals},null,2));
