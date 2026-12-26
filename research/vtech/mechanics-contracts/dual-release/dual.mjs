import {makeExperiment} from './src/simulator/catalog.js';
import {physicalWorld} from './src/backends/physical.js';
import fs from 'node:fs';
const dt=1/960;
const rows=[];
function hinge(s){const m=s.mechanisms.find(x=>x.id==='gate/rocker');return {angle:2*Math.atan2(m.rotation[2],m.rotation[3]),omega:Math.hypot(...m.angularVelocity)};}
function dist(a,b){return Math.hypot(...a.map((v,i)=>v-b[i]));}
for(const delay of [48,96,144,192,240,288,384,480,576,672,768])for(const offset of [0,-.002,.002])for(const init of ['left','right']){
 const e=makeExperiment({component:'t-gate',scale:1,initialState:init});e.marble.position[0]+=offset;
 const w=await physicalWorld(e.circuit,{timestep:dt});const a={...e.marble,id:'a'},b={...e.marble,id:'b'};
 const row={delay,offset,init,admitted:false,events:{a:null,b:null},minimumSeparation:null,pass:false};
 try{
  w.addMarble(a);let prevA=w.snapshot('a'),prevB=null;const start=hinge(prevA);
  const targetA=start.angle>0?'right':'left',targetB=start.angle>0?'left':'right';
  row.targets=[targetA,targetB];row.start=start;
  const port=e.circuit.port(e.instance.id,targetA);
  const clearance=s=>s.position.reduce((sum,v,i)=>sum+(v-port.position[i])*port.normal[i],0);
  e.resetObservation(0);let lastStable=0;
  for(let k=0;k<=2400;k++){
   if(k===delay){
    const separation=dist(prevA.position,b.position);row.release={distance:separation,firstPosition:prevA.position,hinge:hinge(prevA),firstEvent:row.events.a,clearance:clearance(prevA)};
    if(separation<.022){row.reason='overlapping insertion';break;}
    w.addMarble(b);prevB=w.snapshot('b');row.admitted=true;row.minimumSeparation=separation;
   }
   if(k===2400)break;
   w.step();const s=w.snapshot('a');
   if(!row.events.a){const ev=e.observe(prevA,s);if(ev)row.events.a={tick:k+1,status:ev.status,output:ev.output,position:s.position,hinge:hinge(s)};}
   prevA=s;
   if(prevB){const sb=w.snapshot('b');row.minimumSeparation=Math.min(row.minimumSeparation,dist(s.position,sb.position));
    if(!row.events.b){const ev=e.observe(prevB,sb);if(ev)row.events.b={tick:k+1,status:ev.status,output:ev.output,position:sb.position,hinge:hinge(sb)};}prevB=sb;
   }
   const hs=hinge(s),stable=Math.abs(hs.angle-start.angle)<=.01&&hs.omega<=.05;
   lastStable=stable?lastStable+1:0;
  }
  row.end=hinge(prevA);row.lastStable=lastStable;
  if(row.admitted){const x=row.events.a,y=row.events.b;row.pass=x?.status==='exited'&&y?.status==='exited'&&x.output===targetA&&y.output===targetB&&x.tick<y.tick&&lastStable>=48; if(!row.pass)row.reason='exit/order/final readiness failure';}
  rows.push(row);
 }finally{w.dispose();}
}
const groups=[...new Set(rows.map(x=>x.delay))].map(d=>{const r=rows.filter(x=>x.delay===d);return {delay:d,ms:d*dt*1000,passed:r.filter(x=>x.pass).length,failed:r.filter(x=>x.admitted&&!x.pass).length,rejected:r.filter(x=>!x.admitted).length,firstExitedAtSecondRelease:r.filter(x=>x.admitted&&x.release.firstEvent?.status==='exited').length};});
fs.writeFileSync('dual-receipt.json',JSON.stringify({groups,rows},null,2)+'\n');console.log(JSON.stringify(groups,null,2));
