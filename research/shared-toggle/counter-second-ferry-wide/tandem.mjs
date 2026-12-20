import {vertices as prior, faces} from '../tandem-exact-clearance/bridge.mjs';
import {ferry} from '../../../src/components/ferry.js';
import {yawRotation,yawVector,multiply} from '../../../src/geometry/transforms.js';

const ref=[-.24650942409038544,-.11726332096338272,.48];
export const first=[-1.26,-.06,.09];
const rotate=p=>[-p[2],p[1],p[0]];
const sub=(a,b)=>a.map((v,i)=>v-b[i]),add=(a,b)=>a.map((v,i)=>v+b[i]);
const transform=p=>add(first,rotate(sub(p,ref)));
export const second=transform([-.25024517500400545,-.05764285488009453,.681]);
export const vertices=prior.map(transform).map((p,i)=>i<4?p:[p[0],p[1],p[2]+.007]);
export const plate={position:[0,0,0],rotation:[0,0,0,1],motion:'fixed',friction:.08,restitution:0,
 shape:{kind:'trimesh',vertices:vertices.flat(),indices:faces.flatMap(([a,b,c,d])=>[a,b,c,a,c,d])}};
const dot=(a,b)=>a.reduce((s,v,i)=>s+v*b[i],0), cross=([a,b,c],[x,y,z])=>[b*z-c*y,c*x-a*z,a*y-b*x];
const basis=q=>[0,1,2].map(i=>{
 const t=[0,0,0,0]; t[i]=1;
 return multiply(multiply(q,t),q.map((v,j)=>j===3?v:-v)).slice(0,3);
});
const mount=(where,id)=>ferry().physical(id).bodies.map(b=>({...b,
 position:add(where,yawVector(b.position,Math.PI)),rotation:multiply(yawRotation(Math.PI),b.rotation)}));
const shafts=faces.map(([a,b,c])=>cross(sub(vertices[b],vertices[a]),sub(vertices[c],vertices[a])));
const edges=faces.flatMap(f=>f.map((i,j)=>sub(vertices[i],vertices[f[(j+1)%4]])));
function gap(b){
 const axes=basis(b.rotation), nns=axes.concat(shafts,edges.flatMap(e=>axes.map(axis=>cross(e,axis))));
 const rad=(n)=>axes.reduce((s,d,i)=>s+b.shape.size[i]*Math.abs(dot(d,n))/2,0);
 return Math.max(...nns.filter(n=>Math.hypot(...n)>1e-10).map(n=>{
  const p=n.map(v=>v/Math.hypot(...n)), xs=vertices.map(v=>dot(v,p)), c=dot(b.position,p), r=rad(p);
  return Math.max(c-r-Math.max(...xs),Math.min(...xs)-c-r);
 }));
}
function limits(body){
 const [x]=body.position;
 if(body.shape.kind==='box'){
  const r=basis(body.rotation).reduce((v,n,i)=>v+Math.abs(n[0])*body.shape.size[i]/2,0);
  return [x-r,x+r];
 }
 const b=basis(body.rotation).map(v=>v[0]); let lo=Infinity,hi=-Infinity;
 for(const part of body.shape.children){
  const axes=basis(part.rotation);
  for(let i=0;i<8;i++){
   const p=part.position.map((v,j)=>v+axes.reduce((s,axis,k)=>s+axis[j]*part.shape.size[k]/2*(i&1<<k?1:-1),0));
   const center=x+b[1]*p[1], amp=Math.hypot(b[0],b[2])*Math.hypot(p[0],p[2]);
   lo=Math.min(lo,center-amp);hi=Math.max(hi,center+amp);
  }
 }
 return [lo,hi];
}
export function check(arrivals){
 const one=mount(first,'first'), two=mount(second,'second'), all=[...one,...two];
 const ext=xs=>[Math.min(...xs.flatMap(limits)),Math.max(...xs.flatMap(limits))];
 const oneX=ext(one), twoX=ext(two), px=vertices.map(p=>p[0]), pz=vertices.map(p=>p[2]);
 const pX=[Math.min(...px),Math.max(...px)], pZ=[Math.min(...pz),Math.max(...pz)];
 const gapAB=oneX[0]-twoX[1];
 const fix=all.filter(b=>b.shape.kind==='box').map(b=>({name:b.id,gap:gap(b)}));
 const [r1,r2]=all.filter(b=>b.shape.kind==='compound').map(limits);
 const rotorGaps=[r1[0]-pX[1],pX[0]-r2[1]];
 // A full radius inset in Z at both support lips under a ballistic
 // lateral continuation. The surface and ball can modify this velocity.
 const travel=[vertices[0][0],vertices[1][0]];
 const projected=arrivals.map(a=>({initial:a.initial,hz:a.hz,z:travel.map(x=>
   first[2]+a.crest.offset[2]+(x-(first[0]-.18))/a.crest.velocity[0]*a.crest.velocity[2])}));
 const collectorWest=-1.2601000000000002;
 const preflightMargins=[gapAB,...fix.map(x=>x.gap),...rotorGaps,collectorWest-Math.max(pX[1],twoX[1])];
 return {first,second,oneX,twoX,pX,pZ,travel,lipY:[vertices[0][1],vertices[1][1]],gapAB,fix,rotorGaps,projected,
  pass:preflightMargins.every(v=>v>.00002)&&
    projected.every(a=>a.z.every(z=>z>pZ[0]+.011&&z<pZ[1]-.011))};
}
