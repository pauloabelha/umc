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

import {vertices as reference,faces} from './bridge.mjs';
const b2=[b[0],b[1],.681], sub=(a,b)=>a.map((v,i)=>v-b[i]);
let vertices=reference;
const axes=faces.map(([a,b,c])=>cross(sub(vertices[b],vertices[a]),sub(vertices[c],vertices[a])));
const edges=faces.flatMap(f=>f.map((q,i)=>sub(vertices[q],vertices[f[(i+1)%4]])));
const err = .0005;
function gap(x, boxError=0){
 const u=basis(x.rotation), nns=u.concat(axes,edges.flatMap(e=>u.map(k=>cross(e,k))));
 const rad=(n)=>u.reduce((s,d,i)=>s+x.shape.size[i]*Math.abs(dot(d,n))/2,0);
 return Math.max(...nns.filter(n=>Math.hypot(...n)>1e-10).map(n=>{
  const a=Math.hypot(...n);n=n.map(v=>v/a); const p=vertices.map(v=>dot(v,n)),c=dot(x.position,n),r=rad(n);
  return Math.max(c-r-Math.max(...p),Math.min(...p)-c-r)
      - boxError*n.reduce((sum,v)=>sum+Math.abs(v),0);
 }))*1000;
}
const delta=b2.map((v,i)=>v-a[i]);
const third=b2.map((v,i)=>v+delta[i]), fourth=third.map((v,i)=>v+delta[i]);
const parts=[...mount(third,'third'),...mount(fourth,'fourth')];
const ends=[-err,err];
const shifts=[[0,0,0],...ends.flatMap(x=>ends.flatMap(y=>ends.map(z=>[x,y,z])))];
const relief=.00125;
const modified=parts.map(x=>{
 const sign=x.id==='third/out-floor'?-1:x.id==='fourth/in-floor'?1:0;
 if(!sign)return x;
 return {...x,position:x.position.map((q,i)=>q+(i===2?sign*relief/2:0)),
 shape:{...x.shape,size:x.shape.size.map((q,i)=>q-(i===0?relief:0))}};
});
function screen(boxes, cut){
 return shifts.map(shift=>{
  vertices=reference.map(p=>p.map((v,i)=>v+2*delta[i]+shift[i]));
  const byGap=boxes.map(x=>({id:x.id,signedAxisGapMM:gap(x)})).sort((a,b)=>a.signedAxisGapMM-b.signedAxisGapMM);
  const z0=.660+2*delta[2]-cut,z1=.681+2*delta[2]+cut;
  const p0=vertices[0],p1=vertices[1];
  const gaps=[p0[2]-z0,z1-p1[2]].map(x=>x*1000);
  const steps=[p0[1]-(-.05726332096338273+2*delta[1]), -.05764285488009453+2*delta[1]-p1[1]].map(x=>x*1000);
  const span=Math.max(0,...gaps),sag=11-Math.sqrt(121-span*span/4);
  return {shiftMM:shift.map(x=>1000*x),limiting:byGap[0],penetrating:byGap.filter(x=>x.signedAxisGapMM<0),
          floorToPlateSpanMM:gaps, floorTopStepMM:steps, sagMM:sag,
          pass:byGap[0].signedAxisGapMM>0&&span<=2&&sag<=.05&&steps.every(x=>Math.abs(x)<=.6)};
 });
}
function completeCube(boxes,cut) {
 const cornersAndNominal=screen(boxes,cut);
 vertices=reference.map(p=>p.map((v,i)=>v+2*delta[i]));
 const separatingPlaneBounds=boxes.map(x=>({id:x.id,worstCaseGapLowerBoundMM:gap(x,err)}))
       .sort((a,b)=>a.worstCaseGapLowerBoundMM-b.worstCaseGapLowerBoundMM);
 const allFixedPairsCertified=separatingPlaneBounds.every(x=>x.worstCaseGapLowerBoundMM>0);
 const maxSpanMM=Math.max(0,...cornersAndNominal.flatMap(r=>r.floorToPlateSpanMM));
 const maxAbsStepMM=Math.max(...cornersAndNominal.flatMap(r=>r.floorTopStepMM.map(Math.abs)));
 const maxSagMM=11-Math.sqrt(121-maxSpanMM*maxSpanMM/4);
 const centerLaneCertified=maxSpanMM<=2&&maxAbsStepMM<=.6&&maxSagMM<=.05;
 return {allFixedPairsCertified,centerLaneCertified,maxSpanMM,maxAbsStepMM,maxSagMM,
         separatingPlaneBounds,cornersAndNominal};
}
console.log(JSON.stringify({old:completeCube(parts,0),relieved:completeCube(modified,relief)},null,2));
