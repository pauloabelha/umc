import {makeExperiment} from './src/simulator/catalog.js';
import {physicalWorld} from './src/backends/physical.js';
import fs from 'node:fs';
const dt=1/960,S=Math.sqrt(170),az=5*9810*13/(7*170),half=2.5*S;
let cases=[];
for(const x of [86,88,90,92,94])for(const pose of ['left','right'])cases.push({x,y:73,z:5,r:11,pose,kind:'nominal'});
for(const x of [86,94])for(const y of [72,74])for(const z of [4,6])for(const r of [10.9,11.1])for(const pose of ['left','right'])cases.push({x,y,z,r,pose,kind:'corner'});
function summary(s,k,c){return {k,time:s.time,p:s.position,v:s.velocity,spin:s.angularVelocity,angle:2*Math.atan2(s.mechanisms[0].rotation[2],s.mechanisms[0].rotation[3]),omega:Math.hypot(...s.mechanisms[0].angularVelocity),contacts:c};}
const rows=[];
for(const c of cases){
 const e=makeExperiment({component:'t-gate',scale:1,initialState:c.pose});e.marble.position=[c.x,c.y,c.z].map(v=>v/1000);e.marble.radius=c.r/1000;
 const w=await physicalWorld(e.circuit,{timestep:dt});w.addMarble(e.marble);e.resetObservation(0);
 const h=55.5+(c.r+2)*S/13+(32.5-c.z)/13,f=Math.sqrt(2*(c.y-h)/9810),vz0=5*9810*f*13/(7*170);
 const zlip=65+(c.r+2)/S,roll=(Math.sqrt(vz0*vz0+2*az*(zlip-c.z))-vz0)/az;
 const pred={time:f+roll,vt:(vz0+az*roll)*S/13};
 let prev=w.snapshot(e.marble.id),lip=null,rock=null,lastFloor=null,event=null,records=[],otherFirst=null;
 try{
  for(let k=1;k<=1920;k++){
   w.step();const s=w.snapshot(e.marble.id),contacts=w.allContacts(e.marble.id),r=summary(s,k,contacts);
   const q=(-(s.position[1]*1000-55.5)+13*(s.position[2]*1000-32.5))/S;
   if(q>=half&&!lip)lip=r;
   const floor=(contacts['gate/in-floor']?.solver??0)>0,rocker=(contacts['gate/rocker']?.solver??0)>0;
   if(floor&&!rock)lastFloor=r;
   if(!rock&&rocker)rock=r;
   if(lip&&!otherFirst&&Object.entries(contacts).some(([id,a])=>id!=='gate/in-floor'&&id!=='gate/rocker'&&a.solver>0))otherFirst=r;
   if(lip||k>380)records.push(r);
   event=e.observe(prev,s);prev=s;if(event)break;
  }
 }finally{w.dispose();}
 let error=null,gap=null,otherBetween=[],flight=null;
 if(lip){const vt=(-lip.v[1]+13*lip.v[2])*1000/S;error={timeMs:Math.abs(lip.time-pred.time)*1000,tangentMmS:Math.abs(vt-pred.vt)};}
 if(lip&&lastFloor&&rock){gap=lastFloor.k-lip.k;let mid=records.filter(r=>lastFloor.k<r.k&&r.k<rock.k);otherBetween=mid.filter(r=>Object.values(r.contacts).some(x=>x.solver>0)).map(r=>({k:r.k,contacts:r.contacts}));
  if(mid.length>0&&!otherBetween.length){let pe=0,ve=0;for(const a of mid){let t=(a.k-lastFloor.k)*dt,p=lastFloor.p.map((v,i)=>v+lastFloor.v[i]*t+(i===1?-9.81*t*t/2:0)),v=lastFloor.v.map((v,i)=>v+(i===1?-9.81*t:0));pe=Math.max(pe,Math.hypot(...a.p.map((x,i)=>x-p[i]))*1000);ve=Math.max(ve,Math.hypot(...a.v.map((x,i)=>x-v[i]))*1000);}flight={samples:mid.length,posMm:pe,velMmS:ve,pass:pe<=.5&&ve<=5};}
 }
 rows.push({case:c,pred,lip,lastFloor,rock,otherFirst,otherBetween,gap,error,flight,event:event?{status:event.status,output:event.output,time:event.time}:null,records:lip?records.filter(r=>r.k>=lip.k-3&&(!rock||r.k<=rock.k+3)):records});
}
const stats={cases:rows.length,withLip:rows.filter(r=>r.lip).length,withRocker:rows.filter(r=>r.rock).length,lipPredictionPass:rows.filter(r=>r.error&&r.error.timeMs<=2&&r.error.tangentMmS<=5).length,lateFloor:rows.filter(r=>r.gap>2).length,gapMin:Math.min(...rows.map(r=>r.gap)),gapMax:Math.max(...rows.map(r=>r.gap)),otherContactDuringGap:rows.filter(r=>r.otherBetween.length).length,flightCandidates:rows.filter(r=>r.flight).length,flightPass:rows.filter(r=>r.flight?.pass).length,correctExits:rows.filter(r=>r.event?.status==='exited'&&r.event.output===r.case.pose).length,maxLipErrorMs:Math.max(...rows.map(r=>r.error?.timeMs??0)),maxLipErrorV:Math.max(...rows.map(r=>r.error?.tangentMmS??0))};
fs.writeFileSync('lip-receipt.json',JSON.stringify({stats,rows},null,2)+'\n');console.log(JSON.stringify(stats,null,2));
