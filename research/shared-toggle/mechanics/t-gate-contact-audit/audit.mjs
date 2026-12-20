import assert from 'node:assert/strict';
import {makeExperiment} from './src/simulator/catalog.js';
import {physicalWorld} from './src/backends/physical.js';
const rows=[];
for(const initialState of ['left','right']){
 const e=makeExperiment({component:'t-gate',scale:1,initialState});
 const w=await physicalWorld(e.circuit,{timestep:1/960});
 w.addMarble(e.marble);
 let cur=w.snapshot(e.marble.id);
 function snapshotAngle(s){
   const r=s.mechanisms.find(x=>x.id==='gate/rocker').rotation;
   return 2*Math.atan2(r[2],r[3]);
 }
 for(let n=0;n<8;n++){
  const expected=(n+(initialState==='right'?1:0))%2?'right':'left';
  const angleStart=snapshotAngle(cur);
  const start=cur.time; let result=null, firstRock=null,lastRock=null,minY=cur.position[1],cutoff=null,cross=0,prevSign=Math.sign(angleStart);
  for(let i=0;i<960*10;i++){
    w.step();const next=w.snapshot(e.marble.id);
    if(w.transportContacts(e.marble.id).includes('gate/rocker')){firstRock??=next.time;lastRock=next.time}
    const sign=Math.sign(snapshotAngle(next))||prevSign; if(sign!==prevSign){cutoff??=next.time;cross++} prevSign=sign;
    result=e.observe(cur,next); cur=next;minY=Math.min(minY,cur.position[1]);if(result)break;
  }
  assert.equal(result?.status,'exited');assert.equal(result?.output,expected);
  assert.equal(snapshotAngle(cur)>0?'right':'left',expected==='right'?'left':'right');
  rows.push({initialState,n,expected,angleStart,start,end:cur.time,position:cur.position,velocity:cur.velocity,firstRock,lastRock,cutoff,cross,minY,endAngle:snapshotAngle(cur)});
  assert.ok(firstRock!==null&&cross===1&&lastRock<cur.time);
  if(n<7){cur=w.releaseMarble(e.marble.id,e.marble.position,[0,0,0]);e.resetObservation(cur.time);}
 }
 w.dispose();
}
console.log(JSON.stringify({solver:{rapier:'0.20.0',hz:960,lengthUnit:.1,solverIterations:12,gravity:-9.81,marbleMassKg:.005},rows},null,2));
