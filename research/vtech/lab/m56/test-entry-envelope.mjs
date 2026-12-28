// Incoming-state diagnostic, not a stock feeder: the physical geometry and
// frozen magnetic parameters are unchanged. Each marble is initialized once
// before time starts. We measure capture and exact outlet crossings; no
// repositioning, steering, or reset after the first simulation step.
import {readFileSync} from 'node:fs';
import {fileURLToPath} from 'node:url';
import {resolve} from 'node:path';
import {initPhysics,createLab,DT} from './physics.mjs';
import {PITCH,RADIUS} from './catalog.mjs';
import {observedPort} from './trial-receipt.mjs';
const params=JSON.parse(readFileSync(new URL('./basin-protocol.json',import.meta.url))).center;
await initPhysics();
export function trial(input){
 const {material,s,gap,tangent,normal,offset}=input;
 const l=createLab('m56',{sourceHandoff:'b01',...params});
 l.field=params.field;l.sigma=params.sigma;
 if(!l.drop(material,tangent,offset,gap))throw Error('unexpected empty-world admission failure');
 const b=l.balls[0],{e,up}=l.strip;
 const pos=l.strip.p(s,-RADIUS-.012-gap,offset),vel=[tangent*e[0]+normal*up[0],tangent*e[1]+normal*up[1],0];
 b.body.setTranslation({x:pos[0]*PITCH,y:pos[1]*PITCH,z:pos[2]*PITCH},true);
 b.body.setLinvel({x:vel[0],y:vel[1],z:vel[2]},true);
 const bed=l.strip.p(l.strip.span,0)[1]-params.receiverClearance;
 const stripHandle=[...l.colliderLabels].find(([,label])=>label==='M-56/contact strip')[0];
 const stripCollider=l.world.getCollider(stripHandle),visits=[];
 let a=pos,firstContact=null,minGap=Infinity;
 for(let i=0;i<4/DT;i++){
  l.step();
  const q=Object.values(b.body.translation()).map(v=>v/PITCH),vv=b.body.linvel();
  // Actual Rapier contact manifold, not just magnetic proximity.
  if(firstContact===null)l.world.contactPair(b.collider,stripCollider,manifold=>{
   for(let j=0;j<manifold.numContacts();j++)if(manifold.contactDist(j)<=0 && firstContact===null)firstContact={tick:i+1,position:q,velocity:[vv.x,vv.y,vv.z],distance:manifold.contactDist(j)};
  });
  const x=q[0]-l.strip.origin[0],y=q[1]-l.strip.origin[1];
  const st=x*e[0]+y*e[1],nt=x*up[0]+y*up[1];
  if(st>=0&&st<=l.strip.span)minGap=Math.min(minGap,Math.abs(nt+RADIUS));
  const port=observedPort(a,q,vv.x,bed,params);
  if(port)visits.push({port,t:l.time,position:q,velocity:[vv.x,vv.y,vv.z]});
  a=q;
 }
 const expected=material==='metal'?'far':'near',pass=visits.length===1&&visits[0].port===expected;
 const row={input,initialPosition:pos,initialVelocity:vel,firstContact,minimumStripGap:Number.isFinite(minGap)?minGap:null,farEnvelope:b.seen,visits,terminal:a,expected,pass};
 l.free();return row;
}
// Predeclared diagnostic grid: three longitudinal locations and three gaps,
// normal speed towards/away from strip, two tangent speeds and three offsets.
// Every case is retained, including missed capture, wrong exit, and no exit.
// Local follow-up uses disjoint values near the fully passing upstream slice.
if(process.argv[1] && resolve(process.argv[1])===fileURLToPath(import.meta.url)){
const local=process.argv.includes('--local');
for(const s of local?[-.10,-.075,-.06]:[-.20,-.08,.04])
for(const gap of local?[.07,.14,.19]:[.05,.10,.20])
for(const normal of local?[.12,.16,.18]:[-.15,0,.15])
for(const tangent of local?[.30,.40]:[.25,.45])
for(const offset of local?[-.04,.04]:[-.06,0,.06])for(const material of ['ordinary','metal'])
 console.log(JSON.stringify(trial({material,s,gap,tangent,normal,offset})));
}
