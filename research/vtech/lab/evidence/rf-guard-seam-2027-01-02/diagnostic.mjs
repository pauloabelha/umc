// Two mounted RFs with both confluence approaches. The request
// marble never leaves the world or is reseeded at a seam.
import assert from 'node:assert/strict';
import {rfDecjz} from '../../booklet/library/rf-bit.mjs';
import {initPhysics,DT} from '../../m56/physics.mjs';
import {createWorld,admit,advance} from '../../booklet/shared-physics/components.mjs';
import {xyz} from '../../booklet/shared-physics/sorter.mjs';
import {mountRoute} from '../../booklet/returns/lift.mjs';
import {describeParts} from '../../booklet/m08/assembly.mjs';
import {mountedSurfaces,sourceOverhang} from '../rf-guard-forward-2027-01-02/surface.mjs';
import {clearance} from '../../booklet/loop/clearance.mjs';
import {feedbackRoute as feedback,forwardRoute as forward,mergeApproaches} from '../../booklet/returns/guard-routes.mjs';
const poses=process.argv[3]??'0000';
const parent=rfDecjz(poses);
const params={z:2.4,y:-.95,aLead:.35,bLead:.5};
await initPhysics();const world=createWorld();
try{
 const a=await parent.children[0].mountInto(world,{origin:[0,0,0]});
 const b=await parent.children[1].mountInto(world,{origin:[8,-.30,0]});
 const s=a.frames.R0,t=b.frames.READ;
 const mounted=mountedSurfaces(world,[a,b]);
 const {overhang}=sourceOverhang(mounted,s,'A/Y/S0/far');
 const relief=overhang+.00001;
 const c=forward(s,t,{lead:.30,radius:.135,relief,firstDrop:.025,lastDrop:.025});
 assert.equal(clearance({bodies:[...mounted,...c.bodies()],connections:c.connections}).length,0);
 const back=feedback(b.frames.R1,b.frames.FLIP,{lead:1.2,west:.30,relief:sourceOverhang(mounted,b.frames.R1,'B/Y/S1/far').overhang+.00001}).c;
 const {m,ar,br}=mergeApproaches(a.frames.R1,b.frames.Done,{...params,relief:sourceOverhang(mounted,a.frames.R1,'A/Y/S1/far').overhang+.00001});
 const complete=process.argv.includes('--complete');
 const firstRise=Number(process.argv.find(x=>x.startsWith('--rise='))?.split('=')[1]??0);
 const wheelCount=firstRise?Math.ceil((a.frames.FLIP.position[1]-m.port('M','out').position[1]-firstRise+.06)/.18):9;
 const exitRoute=complete?feedback(m.port('M','out'),a.frames.FLIP,{count:wheelCount,lead:.6,west:.6,id:'M-return',firstRise}).c:null;
 const routes=[c,back,m,ar,br,...(exitRoute?[exitRoute]:[])];
 const hits=clearance({bodies:[...mounted,...routes.flatMap(r=>r.bodies())],connections:routes.flatMap(r=>r.connections)});
 assert.equal(hits.length,0,JSON.stringify(hits));
 const outerMotors=routes.map(r=>mountRoute(world,describeParts(r)));
 const rooms=[...a.rooms,...b.rooms],sorters=rooms.flatMap(r=>r.station.sorters);
 const balls=rooms.map(r=>{const {position,velocity}=r.release('helper',0);return {...admit(world,'B',position,velocity),position};});
 const planes=[['A.R0',s],...c.instances.map(i=>[i.id+'.out',c.port(i.id,'out')]),['B.R0',b.frames.R0],['B.R1',b.frames.R1],...back.instances.map(i=>[i.id+'.out',back.port(i.id,'out')]),['B.Done',b.frames.Done]];
 planes.push(['A.R1',a.frames.R1],...ar.instances.map(i=>[i.id+'.out',ar.port(i.id,'out')]),...br.instances.map(i=>[i.id+'.out',br.port(i.id,'out')]),['M.out',m.port('M','out')]);
 if(exitRoute)planes.push(...exitRoute.instances.map(i=>[i.id+'.out',exitRoute.port(i.id,'out')]),['A.Done',a.frames.Done]);
 const events=[], diagnostic=[];
 const capture = new Map();
 const observe = (r,port) => {
   if (r.id.endsWith('/X') && port === 'merge3.out') capture.set(r.id,{r,until:tick+600,start:tick});
 };
 const xyzv = body => ({position:xyz(body),velocity:Object.values(body.linvel()),spin:Object.values(body.angvel())});
 function diagnose(){
   for(const [id,{r,until,start}] of capture){
     if(tick>until){capture.delete(id);continue}
     const h=balls[rooms.indexOf(r)], c=control.body;
     const contacts=[];
     const tray=r.station.b.mover;
     world.contactPairsWith(c.collider(0),other=>{
       world.contactPair(c.collider(0),other,m=>{
         for(let j=0;j<m.numContacts();j++){
           const impulse=m.contactImpulse(j);
           if(impulse>0)contacts.push({kind:other.parent()?.handle===tray.handle?'tray':other.parent()?.handle===h.body?.handle?'helper':'other',handle:other.handle,position:Object.values(other.translation()),impulse});
         }
       })
     });
     if(tick===start||contacts.length||tick%12===0)diagnostic.push({room:id,tick,age:tick-start,control:xyzv(c),helper:h.body?xyzv(h.body):null,held:r.station.b.held(r.localCells(h.position)),angle:r.station.b.angle(),traySpin:Object.values(tray.angvel()),phase:r.station.phases.words(),contacts});
   }
 }
 let tick=0, control;
 const state=()=>rooms.map(r=>({word:r.station.d.word(),phase:r.station.phases.words(),settled:r.station.isSettled()}));
 function step(){
  tick++;
  for(const r of rooms)r.station.transport.advance(tick*DT);
  for(const m of [...a.motors,...b.motors,...outerMotors])m.advance(tick*DT);
  advance(world,balls,sorters);
  for(const b of balls){
   if(!b.body)continue;
   const before=b.position,after=xyz(b.body),velocity=b.body.linvel();
   for(const r of rooms)if(Math.abs(after[0]-r.offset[0])<=.72)
     r.station.sample(r.localCells(before),r.localCells(after),velocity,tick,port=>{
       if(b===control&&port){events.push({kind:'internal',port:r.id+'/'+port,tick,position:after,velocity:Object.values(velocity),spin:Object.values(b.body.angvel())});observe(r,port);}
     });
   if(b===control)for(const [port,f] of planes){
    const axis=Math.abs(f.normal[0])>.5?0:2,sign=Math.sign(f.normal[axis]);
    if((before[axis]-f.position[axis])*sign<0&&(after[axis]-f.position[axis])*sign>=0&&
      Math.abs(after[2-axis]-f.position[2-axis])<.032&&Math.abs(after[1]-f.position[1])<.045)
      events.push({kind:'route',port,tick,position:after,velocity:Object.values(velocity)});
   }
   b.position=after;
  }
  if(control?.body)diagnose();
 }
 for(let i=0;i<1440;i++)step();
 const before=state(),held=rooms.map((r,i)=>r.station.b.held(r.localCells(balls[i].position)));
 assert(held.every(Boolean));assert(before.every(r=>r.settled));
 const entry=a.admissions.READ(0);
 control={...admit(world,'C',entry.position,entry.velocity),position:entry.position};
 balls.push(control);
 const terminals=['B.R0',complete?'A.Done':'M.out'];
 const duration=Number(process.argv[2]??320);
 assert(Number.isFinite(duration)&&duration>0);
 const limit=tick+Math.ceil(duration/DT);
 let stop='time limit';
 while(tick<limit){
   step();
   const exitEvent=events.find(e=>e.kind==='route'&&terminals.includes(e.port));
   if(exitEvent){stop=exitEvent.port;break;}
   if(control.position[1]<-2){stop='escaped';break;}
   if(tick-(events.at(-1)?.tick??1440)>Math.ceil(50/DT)){stop='no observation for 50 s';break;}
 }
 const exit=terminals.includes(stop)?{tick,position:control.position,velocity:Object.values(control.body.linvel())}:null;
 if(exit){
   // M.out is only the frontier of the partial installation. B.R0
   // and A.Done are actual public terminals. Keep the helpers and clock.
   world.removeRigidBody(control.body);control.body=null;
   const until=tick+Math.ceil(50/DT), earliest=tick+Math.ceil(1.5/DT);
   while(tick<until){
     step();
     if(tick>=earliest&&rooms.every((r,i)=>r.station.b.held(r.localCells(balls[i].position))&&r.station.isSettled()))break;
   }
 }
 const crossings=events.filter(e=>e.kind==='route').map(e=>e.port);
 const expected=['A.R0',...c.instances.map(i=>i.id+'.out')];
 // A complete forward route is a prefix in ordered physical crossing observations.
 const returnComplete=expected.every((port,i)=>crossings[i]===port);
 console.log(JSON.stringify({params,poses,duration,stop,returnComplete,complete,...(firstRise?{firstRise,wheelCount}:{}),exit,before,held,tick,elapsed:(tick-1440)*DT,after:state(),resident:rooms.map((r,i)=>r.station.b.held(r.localCells(balls[i].position))),events,diagnostic,final:exit??{position:control.position,velocity:Object.values(control.body.linvel())}},null,2));
}finally{world.free()}
