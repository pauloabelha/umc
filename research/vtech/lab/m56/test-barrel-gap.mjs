// Counterfactual seam stress: reuse observed M18 outlet time gaps at a fixed
// synthetic M56 inlet. This does NOT transfer the measured outlet state or
// claim that a stock connecting track exists. Matched solo trials distinguish
// pair interactions from isolated M56 failures. No state resets inside a pair.
import {readFileSync} from 'node:fs';
import {initPhysics,createLab,DT} from './physics.mjs';
import {PITCH,RADIUS} from './catalog.mjs';
import {observedPort} from './trial-receipt.mjs';
const p=JSON.parse(readFileSync(new URL('./basin-protocol.json',import.meta.url))).center;
const rows=readFileSync(new URL('../booklet/receipts/umc-m18-smooth-exit-state.jsonl',import.meta.url),'utf8').trim().split('\n').map(JSON.parse);
await initPhysics();
async function run(commands){
 const l=createLab('m56',{sourceHandoff:'b01',...p});
 l.field=p.field;l.sigma=p.sigma;
 const bed=l.strip.p(l.strip.span,0)[1]-p.receiverClearance;
 const slots=[],records=[];let next=0;
 for(let i=0;i<Math.ceil((commands.at(-1).at+4)/DT);i++){
  while(next<commands.length&&l.time+DT/2>=commands[next].at){
   const x=commands[next++],{e,up}=l.strip;
   const pos=l.strip.p(x.s,-RADIUS-.012-x.gap,x.offset),vel=[x.tangent*e[0]+x.normal*up[0],x.tangent*e[1]+x.normal*up[1],0];
   const occupied=l.balls.some(b=>Math.hypot(...Object.values(b.body.translation()).map((v,j)=>v/PITCH-pos[j]))<2*RADIUS);
   const accepted=!occupied&&l.drop(x.material,x.tangent,x.offset,x.gap);
   const r={...x,position:pos,velocity:vel,accepted,refusal:accepted?null:occupied?'actual-pose-occupied':'existing-admission-guard',expected:x.material==='metal'?'far':'near',visits:[]};
   records.push(r);
   if(accepted){const b=l.balls.at(-1);b.body.setTranslation({x:pos[0]*PITCH,y:pos[1]*PITCH,z:pos[2]*PITCH},true);b.body.setLinvel({x:vel[0],y:vel[1],z:vel[2]},true);slots.push({r,b,prev:pos});}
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
for(let i=0;i<rows.length;i++){
 const row=rows[i];if(!row.pass)continue;
 const exits=row.exits.map((e,j)=>({...e,material:row.order[j]})).sort((a,b)=>a.tick-b.tick);
 const commands=exits.map((e,j)=>({at:(e.tick-exits[0].tick)/960,material:e.material,s:-.075,gap:.14,normal:.16,tangent:.35,offset:0}));
 const solo=[];for(const cmd of commands)solo.push((await run([{...cmd,at:0}]))[0]);
 const pair=await run(commands);
 console.log(JSON.stringify({sourceRow:i,outlet:exits,spacing:commands[1].at,solo,pair,soloPass:solo.every(r=>r.pass),pairPass:pair.every(r=>r.pass)}));
}
