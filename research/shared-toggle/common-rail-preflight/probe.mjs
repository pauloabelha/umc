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
const nominal=reference.map(p=>p.map((v,i)=>v+2*delta[i]));
const [x0,z0]=[(nominal[0][0]+nominal[4][0])/2,(nominal[0][2]+nominal[1][2])/2];
const identity=[0,0,0,1], B=(id,x,y,z,dx,dy,dz)=>({id,position:[x,y,z],rotation:identity,shape:{kind:'box',size:[dx,dy,dz]}});
const stop=.0555, wallTop=.05935, wallHeight=wallTop-stop, wallY=(wallTop+stop)/2;
const cavity=.0088,wall=.001, outer=cavity+2*wall;
const socket=[B('base',x0,stop-.001,z0,outer,.002,outer),
 B('support',x0,(stop-.002)/2,z0,.008,stop-.002,.008),
 ...[-1,1].flatMap(i=>[B('xwall'+i,x0+i*(cavity+wall)/2,wallY,z0,wall,wallHeight,outer),
 B('zwall'+i,x0,wallY,z0+i*(cavity+wall)/2,cavity,wallHeight,wall)])];
const keelTop=.0601;
const keel=B('keel',x0,(stop+keelTop)/2,z0,.008,keelTop-stop,.008);
const qrot=yawRotation(yaw), ferries=[third,fourth];
const rotor=ferry().physical('w').bodies.find(x=>x.motion==='kinematic');
if(rotor.drive.kind!=='rotation'||JSON.stringify(rotor.drive.position)!==JSON.stringify(rotor.position)||JSON.stringify(rotor.drive.rotation)!==JSON.stringify(rotor.rotation))throw Error('drive/model mismatch');
const qr=basis(multiply(qrot,rotor.rotation)), anchor=yawVector(rotor.position,yaw);
const boxPoints=b=>basis(b.rotation).reduce((ps,axis,i)=>ps.flatMap(p=>[-1,1].map(s=>p.map((q,j)=>q+s*axis[j]*b.shape.size[i]/2))),[b.position]);
const children=rotor.shape.children.flatMap(boxPoints);
const extrema=children.map(p=>{
 const z=anchor[2]+qr[2][2]*p[2], ring=Math.hypot(qr[0][2],qr[1][2])*Math.hypot(p[0],p[1]);
 return [z-ring,z+ring];
});
const local=[Math.min(...extrema.map(x=>x[0])),Math.max(...extrema.map(x=>x[1]))];
const swept=ferries.map(p=>local.map(z=>p[2]+z));
const sweepGap=verts=>Math.min(Math.min(...verts.map(p=>p[2]))-swept[0][1],swept[1][0]-Math.max(...verts.map(p=>p[2])))-err;
const worstBox=b=>Math.min(...modified.flatMap(f=>{
 const a=basis(b.rotation), c=basis(f.rotation);
 const normals=a.concat(c,a.flatMap(i=>c.map(j=>cross(i,j))));
 return [Math.max(...normals.filter(n=>Math.hypot(...n)>1e-10).map(n=>{
  n=n.map(v=>v/Math.hypot(...n));
  const r=(o,a)=>a.reduce((s,v,i)=>s+Math.abs(dot(v,n))*o.shape.size[i]/2,0);
  return Math.abs(dot(sub(b.position,f.position),n))-r(b,a)-r(f,c)-err*n.reduce((s,v)=>s+Math.abs(v),0);
 }))];
}));
const legDist=.012, railY=.025, railThickness=.008;
const rail=B('common-rail',x0,railY,z0,.008,railThickness,.032);
const names=['third/out-floor','fourth/in-floor'];
const legs=names.map((id,i)=>{
 const f=modified.find(b=>b.id===id), z=z0+(i===0?-legDist:legDist);
 const u=basis(f.rotation)[1];
 const y=f.position[1]-u[2]*(z-f.position[2])/u[1];
 const bottom=railY,top=y;
 return B('leg-'+id,x0,(bottom+top)/2,z,.008,top-bottom,.008);
});
function pairGap(b,f,error){
 const a=basis(b.rotation),c=basis(f.rotation);
 const nns=a.concat(c,a.flatMap(u=>c.map(v=>cross(u,v))));
 const rad=(p,ax,n)=>ax.reduce((s,v,i)=>s+Math.abs(dot(v,n))*p.shape.size[i]/2,0);
 return Math.max(...nns.filter(n=>Math.hypot(...n)>1e-10).map(n=>{
  n=n.map(v=>v/Math.hypot(...n));
  return Math.abs(dot(sub(b.position,f.position),n))-rad(b,a,n)-rad(f,c,n)-error*n.reduce((s,v)=>s+Math.abs(v),0);
 }))*1000;
}
const support=socket.find(b=>b.id==='support');
const add=[rail,...legs];
const contacts=[[rail,support],...legs.flatMap((leg,i)=>[[leg,rail],[leg,modified.find(f=>f.id===names[i])]])];
const joints=contacts.map(([p,q])=>({a:p.id,b:q.id,worstPenetrationMM:-pairGap(p,q,0)}));
const foreign=add.flatMap(p=>modified.filter(q=>!contacts.some(([a,b])=>p===a&&q===b)).map(q=>({a:p.id,b:q.id,gapMM:pairGap(p,q,err)}))).sort((a,b)=>a.gapMM-b.gapMM);
const rotorMM=Math.min(...add.map(b=>1000*sweepGap(boxPoints(b))));
const reachable=(pairs,from,to)=>{const seen=new Set([from]);for(let i=0;i<=pairs.length;i++)for(const [a,b] of pairs){if(seen.has(a))seen.add(b);if(seen.has(b))seen.add(a);}return seen.has(to);};
const links=joints.filter(r=>r.worstPenetrationMM>0).map(r=>[r.a,r.b]);
const cut=links.filter(e=>!e.includes(legs[0].id));
const registered=e=>names.every(id=>reachable(e,support.id,id));
const misregisteredMM=completeCube(modified,relief).maxSpanMM+3;
console.log(JSON.stringify({candidate:add,joints,foreignWorst:foreign.slice(0,6),rotorMM,positive:registered(links)&&foreign[0].gapMM>0&&rotorMM>0,registeredWithCut:registered(cut),misregisteredMM},null,2));
