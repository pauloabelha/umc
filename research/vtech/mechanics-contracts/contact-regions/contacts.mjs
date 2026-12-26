import {makeExperiment} from './src/simulator/catalog.js';
import {physicalWorld} from './src/backends/physical.js';
import fs from 'node:fs';
const dt=1/960;
const base=JSON.parse(fs.readFileSync('baseline.json')).rows.filter(x=>x.admitted);
const rows=[];
function hinge(s){const m=s.mechanisms.find(x=>x.id==='gate/rocker');return {angle:2*Math.atan2(m.rotation[2],m.rotation[3]),omega:Math.hypot(...m.angularVelocity)};}
function cmp(a,b){return a?.status===b?.status&&a?.output===b?.output&&a?.tick===b?.tick&&JSON.stringify(a?.position)===JSON.stringify(b?.position)&&JSON.stringify(a?.hinge)===JSON.stringify(b?.hinge);}
for(const ref of base){
 const {delay,offset,init}=ref;
 const e=makeExperiment({component:'t-gate',scale:1,initialState:init}); e.marble.position[0]+=offset;
 const w=await physicalWorld(e.circuit,{timestep:dt});
 const a={...e.marble,id:'a'},b={...e.marble,id:'b'};
 const row={delay,offset,init,events:{a:null,b:null},pairTicks:{aR:[],bR:[],ab:[]},impulses:{aR:[],bR:[],ab:[]},bothR:[],minSeparation:null};
 try {
  w.addMarble(a);let prevA=w.snapshot('a'),prevB=null;
  e.resetObservation(0);
  for(let k=0;k<=2400;k++){
   if(k===delay){const s=Math.hypot(...prevA.position.map((v,i)=>v-b.position[i]));if(s<.022)throw Error('baseline inadmissible');w.addMarble(b);prevB=w.snapshot('b');row.minSeparation=s;}
   if(k===2400)break;
   w.step();const sa=w.snapshot('a');
   if(!row.events.a){const ev=e.observe(prevA,sa);if(ev)row.events.a={tick:k+1,status:ev.status,output:ev.output,position:sa.position,hinge:hinge(sa)};}
   prevA=sa;
   if(prevB){const sb=w.snapshot('b');row.minSeparation=Math.min(row.minSeparation,Math.hypot(...sa.position.map((v,i)=>v-sb.position[i])));if(!row.events.b){const ev=e.observe(prevB,sb);if(ev)row.events.b={tick:k+1,status:ev.status,output:ev.output,position:sb.position,hinge:hinge(sb)};}prevB=sb;}
   const c=w.contactSnapshot('a','b','gate/rocker');
   for(const p of ['aR','bR','ab']){
    if(c[p].solverContacts>0)row.pairTicks[p].push(k+1);
    if(c[p].normalImpulse>0)row.impulses[p].push([k+1,c[p].normalImpulse]);
   }
   if(c.aR.solverContacts>0&&c.bR.solverContacts>0)row.bothR.push(k+1);
  }
  row.end=hinge(prevA);row.same=cmp(row.events.a,ref.events.a)&&cmp(row.events.b,ref.events.b)&&JSON.stringify(row.end)===JSON.stringify(ref.end)&&row.minSeparation===ref.minimumSeparation;
  if(!row.same)throw Error(JSON.stringify({row,ref}).slice(0,2000));
  let aR=row.pairTicks.aR,bR=row.pairTicks.bR;
  row.windows={a:[aR[0]??null,aR.at(-1)??null],b:[bR[0]??null,bR.at(-1)??null]};
  row.gap=aR.length&&bR.length?bR[0]-aR.at(-1):null;
  rows.push(row);
 }finally{w.dispose();}
}
let stats={cases:rows.length,exact:rows.filter(x=>x.same).length,allContact:rows.filter(x=>x.gap!==null).length,overlap:rows.filter(x=>x.bothR.length).length,ballBall:rows.filter(x=>x.pairTicks.ab.length).length,minGap:Math.min(...rows.map(x=>x.gap)),maxGap:Math.max(...rows.map(x=>x.gap)),groups:[...new Set(rows.map(x=>x.delay))].map(d=>{let r=rows.filter(x=>x.delay===d);return {delay:d,minGap:Math.min(...r.map(x=>x.gap)),maxGap:Math.max(...r.map(x=>x.gap)),ballBall:r.filter(x=>x.pairTicks.ab.length).length};})};
fs.writeFileSync('contact-receipt.json',JSON.stringify({stats,rows},null,2)+'\n');console.log(JSON.stringify(stats,null,2));
