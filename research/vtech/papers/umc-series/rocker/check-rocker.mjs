import {makeExperiment} from './src/simulator/catalog.js';
import {createSession} from './src/simulator/session.js';
import fs from 'node:fs';
const results=[];
const trials=[0,-.002,.002,-.004,.004];
const pose=state=>state==='right'?0:1; // local hinge +0.4 = left-down
for(const offset of trials) for(const initialState of ['left','right']){
 const e=makeExperiment({component:'t-gate',scale:1,initialState});
 e.marble.position[0]+=offset;
 const s=await createSession(e,'cpu');
 try{
  for(let pass=0;pass<10;pass++){
   const before=s.snapshot(),b=pose(before.componentStates.gate);
   let end;
   for(let step=0;step<600;step++){end=await s.step();if(end.result)break}
   const after=pose(end.componentStates.gate),expected=1-b;
   const output=end.result?.output??null;
   const ok=end.result?.status==='exited' && after===expected && output===(expected===0?'left':'right');
   const r={offsetMetres:offset,initialState,pass:pass+1,beforePose:b,expectedPose:expected,observedPose:after,output,status:end.result?.status??'stalled',time:end.current.time-before.current.time,exitPosition:end.current.position,hingeBefore:before.current.mechanisms,hingeAfter:end.current.mechanisms,ok};
   results.push(r);
   if(end.result?.status!=='exited')break;
   if(pass<9)await s.reenterMarble(); // same rocker and retained body; only marble is reintroduced
  }
 }finally{await s.dispose()}
}
fs.writeFileSync('rocker-cpu-receipt.json',JSON.stringify({note:'Collision-driven model, not stock hardware. Reentry moves the marble only; no rocker reset.',trials,results},null,2)+'\n');
const rows=trials.map(offset=>{const r=results.filter(x=>x.offsetMetres===offset);return {offset,passes:r.filter(x=>x.ok).length,attempted:r.length,planned:20}});
console.log(JSON.stringify(rows,null,2));
