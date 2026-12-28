// Counterfactual seam stress: reuse observed M18 outlet time gaps at a fixed
// synthetic M56 inlet. This does NOT transfer the measured outlet state or
// claim that a stock connecting track exists. Matched solo trials distinguish
// pair interactions from isolated M56 failures. No state resets inside a pair.
import {readFileSync} from 'node:fs';
import {initPhysics,createLab,DT} from './physics.mjs';
import {PITCH,RADIUS} from './catalog.mjs';
import {observedPort} from './trial-receipt.mjs';
const p=JSON.parse(readFileSync(new URL('./basin-protocol.json',import.meta.url))).center;
await initPhysics();
export async function run(commands){
 const l=createLab('m56',{sourceHandoff:'b01',...p});
 l.field=p.field;l.sigma=p.sigma;
 const bed=l.strip.p(l.strip.span,0)[1]-p.receiverClearance;
 const slots=[],records=[];let next=0;
 for(let i=0;i<Math.ceil((commands.at(-1).at+4)/DT);i++){
  while(next<commands.length&&l.time+DT/2>=commands[next].at){
   const x=commands[next++],{e,up}=l.strip;
   const pos=l.strip.p(x.s,-RADIUS-.012-x.gap,x.offset),vel=[x.tangent*e[0]+x.normal*up[0],x.tangent*e[1]+x.normal*up[1],0];
   const occupied=l.balls.some(b=>Math.hypot(...Object.values(b.body.translation()).map((v,j)=>v/PITCH-pos[j]))<2*RADIUS);
   const accepted=l.injectAtBoundary(x.material,pos,vel);
   if(accepted===occupied)throw new Error("admission must reflect actual fixture occupancy");
   const r={...x,position:pos,velocity:vel,accepted,refusal:accepted?null:occupied?'actual-pose-occupied':'existing-admission-guard',expected:x.material==='metal'?'far':'near',visits:[]};
   records.push(r);
   if(accepted){const b=l.balls.at(-1);slots.push({r,b,prev:pos});}
  }
  l.step();
  for(const slot of slots){
   const {r,b,prev}=slot,q=Object.values(b.body.translation()).map(v=>v/PITCH),port=observedPort(prev,q,b.body.linvel().x,bed,p);
   if(port)r.visits.push({port,t:l.time,position:q});
   r.farEnvelope=b.seen;slot.prev=q;
  }
 }
 for(const r of records)r.pass=r.accepted&&r.visits.length===1&&r.visits[0].port===r.expected&&r.visits[0].t-r.at<=4;
 l.free();return records;
}
