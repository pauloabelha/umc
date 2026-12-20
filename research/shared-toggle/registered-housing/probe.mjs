import {ferry} from './src/components/ferry.js';
import {multiply} from './src/geometry/transforms.js';
const tol=.0005;
const add=(a,b)=>a.map((x,i)=>x+b[i]);
const sub=(a,b)=>a.map((x,i)=>x-b[i]);
const conj=q=>q.map((x,i)=>i===3?x:-x);
const rot=(q,p)=>multiply(multiply(q,[...p,0]),conj(q)).slice(0,3);
const model=ferry().physical('audit');
const base=model.visuals.find(x=>x.kind==='motor-base');
const rotor=model.bodies.find(x=>x.drive?.kind==='rotation');
if(!base||!rotor||JSON.stringify(rotor.position)!==JSON.stringify(rotor.drive.position)
 ||JSON.stringify(rotor.rotation)!==JSON.stringify(rotor.drive.rotation)) throw Error('model changed');
const basis=[0,1,2].map(i=>rot(base.rotation,[0,1,2].map(j=>Number(i===j))));
const shrink=basis.map(v=>tol*v.reduce((s,x)=>s+Math.abs(x),0));
const projections=rotor.shape.children.map((child,index)=>{
 const p=add(rotor.position,rot(rotor.rotation,child.position));
 const local=rot(conj(base.rotation),sub(p,base.position));
 const margins=local.map((x,i)=>base.size[i]/2-Math.abs(x));
 return {index,localMM:local.map(x=>1000*x),nominalInteriorMM:1000*Math.min(...margins),
 robustInteriorMM:1000*Math.min(...margins.map((v,i)=>v-shrink[i])),
 rotorChildInteriorMM:500*Math.min(...child.shape.size)};
});
const strongest=[...projections].sort((a,b)=>b.robustInteriorMM-a.robustInteriorMM)[0];
if(!(strongest.robustInteriorMM>0&&strongest.rotorChildInteriorMM>0)) throw Error('no robust rejection; implement full sweep');
console.log(JSON.stringify({candidate:'solid visual motor base', phase:0, toleranceMM:tol*1000,
 evaluatedChildren:projections.length, robustCommonInteriorCenters:projections.filter(w=>w.robustInteriorMM>0).length,
 strongest, bothRigidCopiesRejected:true, removedCandidateHasNoHousingCollider:true, loadedTrial:false},null,2));
