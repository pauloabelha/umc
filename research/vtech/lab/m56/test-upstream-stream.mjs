// Independent mixed streams through the upstream capture neighborhood.
// The candidate geometry is frozen. Injection is a synthetic boundary
// fixture, not a stock feeder; no body is moved after its first step.
import {readFileSync} from 'node:fs';
import {initPhysics,createLab,DT} from './physics.mjs';
import {PITCH,RADIUS} from './catalog.mjs';
import {observedPort} from './trial-receipt.mjs';
const p=JSON.parse(readFileSync(new URL('./basin-protocol.json',import.meta.url))).center;
await initPhysics();
const rng=seed=>()=>((seed=(Math.imul(1664525,seed)+1013904223)>>>0)/4294967296);
for(let seed=3401;seed<=3412;seed++){
 const random=rng(seed),spacing=[.5,.8,1.1][(seed-3401)%3],l=createLab('m56',{sourceHandoff:'b01',...p});
 l.field=p.field;l.sigma=p.sigma;
 const bed=l.strip.p(l.strip.span,0)[1]-p.receiverClearance;
 const commands=Array.from({length:20},(_,i)=>({at:i*spacing,material:random()<.5?'ordinary':'metal',s:-.095+.03*random(),gap:.075+.11*random(),normal:.13+.04*random(),tangent:.31+.08*random(),offset:-.035+.07*random()}));
 const slots=[],records=[];let next=0;
 for(let i=0;i<Math.ceil((commands.at(-1).at+4)/DT);i++){
  if(next<commands.length&&l.time+DT/2>=commands[next].at){
   const x=commands[next++],{e,up}=l.strip;
   const pos=l.strip.p(x.s,-RADIUS-.012-x.gap,x.offset),vel=[x.tangent*e[0]+x.normal*up[0],x.tangent*e[1]+x.normal*up[1],0];
   const occupied=l.balls.some(b=>Math.hypot(...Object.values(b.body.translation()).map((v,j)=>v/PITCH-pos[j]))<2*RADIUS);
   const accepted=!occupied&&l.drop(x.material,x.tangent,x.offset,x.gap);
   const r={...x,position:pos,velocity:vel,accepted,refusal:accepted?null:occupied?'actual-pose-occupied':'existing-admission-guard',expected:x.material==='metal'?'far':'near',visits:[]};
   records.push(r);
   if(accepted){
    const b=l.balls.at(-1);
    b.body.setTranslation({x:pos[0]*PITCH,y:pos[1]*PITCH,z:pos[2]*PITCH},true);
    b.body.setLinvel({x:vel[0],y:vel[1],z:vel[2]},true);
    slots.push({r,b,prev:pos});
   }
  }
  l.step();
  for(const slot of slots){
   const {r,b,prev}=slot,q=Object.values(b.body.translation()).map(v=>v/PITCH),port=observedPort(prev,q,b.body.linvel().x,bed,p);
   if(port)r.visits.push({port,t:l.time,position:q});
   r.farEnvelope=b.seen;slot.prev=q;
  }
 }
 for(const r of records)r.pass=r.accepted&&r.visits.length===1&&r.visits[0].port===r.expected&&r.visits[0].t-r.at<=4;
 console.log(JSON.stringify({seed,spacing,records,pass:records.length===commands.length&&records.every(r=>r.pass)}));
 l.free();
}
