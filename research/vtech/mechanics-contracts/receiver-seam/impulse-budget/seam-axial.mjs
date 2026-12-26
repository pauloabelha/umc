import {makeExperiment} from './src/simulator/catalog.js';
import {physicalWorld} from './src/backends/physical.js';
import {straightTrack} from './src/components/straight-track.js';
import {Circuit} from './src/circuit.js';
import fs from 'node:fs';
const rows=[];
const fixture=(e)=>{
 const tracks=['left','right'].map(side=>{
  const out=e.circuit.port('gate',side);
  return straightTrack().instantiate('receiver-'+side,{position:out.position,yaw:side==='left'?Math.PI:0});
 });
 return new Circuit([e.instance,...tracks],{connections:['left','right'].map(side=>({from:{component:'gate',port:side},to:{component:'receiver-'+side,port:'in'}}))});
};
function row(w,s,k) {
 const m=s.mechanisms.find(v=>v.id==='gate/rocker');
 return {k,p:s.position,v:s.velocity,spin:s.angularVelocity,theta:2*Math.atan2(m.rotation[2],m.rotation[3]),omega:Math.hypot(...m.angularVelocity),contact:w.allContacts(s.id),axial:w.axialContacts(s.id)};
}
const expectedPose=pose=>pose==='left'?.4:-.4;
for(const hz of [960,1920])for(const x of [86,88,90,92,94])for(const pose of ['left','right']){
 const e=makeExperiment({component:'t-gate',scale:1,initialState:pose}); e.marble.position=[x/1000,.073,.005];
 const circuit=fixture(e);
 const w=await physicalWorld(circuit,{timestep:1/hz});w.addMarble(e.marble);e.resetObservation(0);
 let prev=w.snapshot(e.marble.id),gateExit=null,receiverExit=null,status='timeout';
 const records=[row(w,prev,0)];
 try{
  for(let k=1;k<=3*hz;k++){
   w.step();const s=w.snapshot(e.marble.id);records.push(row(w,s,k));
   if(!gateExit){
    const ev=e.observe(prev,s);
    if(ev){gateExit={k,status:ev.status,output:ev.output??null};if(ev.status!=='exited'){status=ev.status;break;}}
   }
   for(const side of ['left','right']){
    const out=circuit.port('receiver-'+side,'out');
    const projected=q=>q.position.reduce((v,p,i)=>v+(p-out.position[i])*out.normal[i],0);
    if(projected(prev)<0&&projected(s)>=0){
     const inside=0<=s.position[1]&&s.position[1]<=.05&&Math.abs(s.position[2]-.09)<.03;
     receiverExit={k,side,inside};
     const a=records.at(-1);
     status=inside&&gateExit?.output===pose&&side===pose&&Math.abs(a.theta-expectedPose(pose))<=.01&&a.omega<=.05?'passed':'bad-exit';
     break;
    }
   }
   if(receiverExit)break;
   if(s.position[1]<-.05){status='escaped';break;}
   prev=s;
  }
 }finally{w.dispose();}
 rows.push({hz,x,pose,gateExit,receiverExit,status,records});
 console.log(JSON.stringify({hz,x,pose,gateExit,receiverExit,status,ticks:records.length-1}));
 fs.writeFileSync('axial-full.json',JSON.stringify({rows})+'\n');
}
