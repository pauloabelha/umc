import {makeExperiment} from './src/simulator/catalog.js';
import {physicalWorld} from './src/backends/physical.js';
import fs from 'node:fs';
const DT=1/960,N=480,hold=48;
const results=[];
function state(s) {
 const m=s.mechanisms.find(x=>x.id==='gate/rocker');
 if(!m)throw Error('missing hinge');
 return {angle:2*Math.atan2(m.rotation[2],m.rotation[3]),omega:Math.hypot(...m.angularVelocity)};
}
function summary(s){return {...state(s),position:s.position,velocity:s.velocity,spin:s.angularVelocity,time:s.time};}
for(const offset of [0,-.002,.002,-.004,.004]) for(const init of ['left','right']){
 const e=makeExperiment({component:'t-gate',scale:1,initialState:init});
 e.marble.position[0]+=offset;
 const w=await physicalWorld(e.circuit,{timestep:DT});
 w.addMarble(e.marble);
 try {
  for(let pass=1;pass<=10;pass++){
   let before=w.snapshot(e.marble.id),prev=before,first=null,ev=null;
   const a=state(before).angle;
   // positive hinge angle = left-down, physical pose 0; negative = right-down pose 1.
   const expectedAngle=a>0?-.4:.4,expectedOut=expectedAngle>0?'left':'right';
   e.resetObservation(before.time);
   for(let i=0;i<8*960+1;i++){
    w.step();const s=w.snapshot(e.marble.id);
    ev=e.observe(prev,s);prev=s;
    if(ev){first=s;break;}
   }
   const row={offset,init,pass,before:summary(before),expectedAngle,expectedOut,event:ev?.status??'no-event',observedOut:ev?.output??null};
   if(!first||ev.status!=='exited'){results.push(row);break;}
   const port=e.circuit.port(e.instance.id,ev.output);
   const clearance=s=>s.position.reduce((acc,v,i)=>acc+(v-port.position[i])*port.normal[i],0);
   const ready=s=>Math.abs(state(s).angle-expectedAngle)<=.01&&state(s).omega<=.05&&clearance(s)>=e.marble.radius;
   row.firstExit=summary(first);row.firstExitTime=first.time-before.time;row.firstExitReady=ready(first);
   let suffix=ready(first)?0:null,maxOmega=state(first).omega;
   const sampled=[{tick:0,...summary(first),clearance:clearance(first),ready:ready(first)}];
   let s=first;const readyWord=[ready(first)?1:0];
   for(let j=1;j<=N;j++){
    w.step();s=w.snapshot(e.marble.id);const r=ready(s);
    maxOmega=Math.max(maxOmega,state(s).omega);readyWord.push(r?1:0);
    if(!r)suffix=null;else if(suffix===null)suffix=j;
    if(j%24===0||j===N)sampled.push({tick:j,...summary(s),clearance:clearance(s),ready:r});
   }
   row.readyDelay=suffix!==null&&N-suffix>=hold?suffix*DT:null;
   row.end=summary(s);row.maxPostExitOmega=maxOmega;row.sampled=sampled;row.readyWord=readyWord.join('');
   row.passed=ev.output===expectedOut&&row.readyDelay!==null;
   results.push(row);
   if(!row.passed)break;
   if(pass<10)w.releaseMarble(e.marble.id,e.marble.position,e.marble.velocity??[0,0,0]);
  }
 } finally {w.dispose();}
}
const exits=results.filter(r=>r.firstExit),ready=results.filter(r=>r.passed);
const stats={planned:100,attempted:results.length,exits:exits.length,correctExit:exits.filter(r=>r.observedOut===r.expectedOut).length,readyAtFirstExit:exits.filter(r=>r.firstExitReady).length,passed:ready.length,minDelay:Math.min(...ready.map(r=>r.readyDelay)),maxDelay:Math.max(...ready.map(r=>r.readyDelay)),maxOmegaAtExit:Math.max(...exits.map(r=>r.firstExit.omega)),minFirstExitTime:Math.min(...exits.map(r=>r.firstExitTime)),maxFirstExitTime:Math.max(...exits.map(r=>r.firstExitTime))};
fs.writeFileSync('readiness-receipt.json',JSON.stringify({stats,results},null,2)+'\n');
console.log(JSON.stringify(stats,null,2));
