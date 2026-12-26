import {makeExperiment} from './src/simulator/catalog.js';
import {createSession} from './src/simulator/session.js';
import fs from 'node:fs';
// Fixed predeclared contrast: identical geometry, contacts, initial release,
// and observer. Change only rigid-body mass and its allocation by collider.
// A hypothetical uniform 1.2 g/cm^3 solid, not an observed material.
const volumes=[90*4*44/1000,4*25*44/1000]; // cm^3
const uniformFraction=volumes[1]/(volumes[0]+volumes[1]);
const variants=[
 {name:'source',massG:1,finFraction:.8},
 {name:'uniform-mass-allocation',massG:1,finFraction:uniformFraction},
 {name:'light-twice-mass',massG:2,finFraction:.8},
 {name:'light-four-times-mass',massG:4,finFraction:.8},
 {name:'uniform-four-grams',massG:4,finFraction:uniformFraction},
 {name:'hypothetical-solid',massG:1.2*(volumes[0]+volumes[1]),finFraction:uniformFraction},
];
const offsets=[0,-.002,.002],initial=['left','right'],passes=4;
const results=[];
const pose=s=>s==='right'?0:1;
for(const v of variants)for(const offset of offsets)for(const initialState of initial){
 const e=makeExperiment({component:'t-gate',scale:1,initialState});
 e.marble.position[0]+=offset;
 const original=e.circuit;
 e.circuit=new Proxy(original,{get(target,p){
   if(p==='bodies') return ()=>target.bodies().map(b=>{
     if(!b.hinge)return b;
     // Existing exact collider geometry; only inertial parameters vary.
     const copy=structuredClone(b);copy.mass=v.massG/1000;
     copy.shape.children[0].massFraction=1-v.finFraction;
     copy.shape.children[1].massFraction=v.finFraction;
     return copy;
   });
   const value=Reflect.get(target,p,target);
   return typeof value==='function'?value.bind(target):value;
 }});
 const s=await createSession(e,'cpu');
 try{
  for(let pass=0;pass<passes;pass++){
   const before=s.snapshot(),b=pose(before.componentStates.gate);let end;
   for(let step=0;step<600;step++){end=await s.step();if(end.result)break}
   const after=pose(end.componentStates.gate),expected=1-b;
   const output=end.result?.output??null,status=end.result?.status??'stalled';
   const q=end.current.mechanisms[0].rotation;
   const angle=2*Math.atan2(q[2],q[3]);
   const ok=status==='exited'&&after===expected&&output===(expected===0?'left':'right')&&Math.abs(Math.abs(angle)-.4)<.01;
   results.push({variant:v.name,offset,initialState,pass:pass+1,beforePose:b,expectedPose:expected,observedPose:after,output,status,angle,time:end.current.time-before.current.time,ok});
   if(status!=='exited')break;
   if(pass+1<passes)await s.reenterMarble();
  }
 }finally{await s.dispose()}
}
const summary=variants.map(v=>{
 const r=results.filter(x=>x.variant===v.name);
 return {...v,pass:r.filter(x=>x.ok).length,attempt:r.length,planned:offsets.length*initial.length*passes,
  failed:r.filter(x=>!x.ok).length,notRun:offsets.length*initial.length*passes-r.length,
  outcomes:Object.fromEntries([...new Set(r.map(x=>x.status))].map(s=>[s,r.filter(x=>x.status===s).length]))};
});
fs.writeFileSync('mass-sensitivity-receipt.json',JSON.stringify({note:'Source model and five mass-only counterfactuals. No fabricated device or material measured.',volumes,uniformFraction,variants,offsets,passes,results,summary},null,2)+'\n');
console.log(JSON.stringify(summary,null,2));
