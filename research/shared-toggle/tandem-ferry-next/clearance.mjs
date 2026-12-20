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
const result=[];
for(const x of mount(a,'first'))for(const y of mount(b,'second')){
 const u=basis(x.rotation),v=basis(y.rotation);
 const delta=y.position.map((z,i)=>z-x.position[i]);
 const rad=(w,size,n)=>w.reduce((r,d,i)=>r+size[i]*Math.abs(dot(d,n))/2,0);
 const gaps=u.concat(v,u.flatMap(r=>v.map(s=>cross(r,s)))).filter(n=>Math.hypot(...n)>1e-10).map(n=>{
   const norm=Math.hypot(...n);n=n.map(z=>z/norm);
   return (Math.abs(dot(delta,n))-rad(u,x.shape.size,n)-rad(v,y.shape.size,n))*1000;
 });
 result.push({first:x.id,second:y.id,signedAxisGapMM:Math.max(...gaps)});
}
const overlaps=result.filter(r=>r.signedAxisGapMM<-.05);
console.log(JSON.stringify({a,b,yaw,pairs:result.length,staticClearancePassed:!overlaps.length,populatedTrials:0,overlaps,result},null,2));
