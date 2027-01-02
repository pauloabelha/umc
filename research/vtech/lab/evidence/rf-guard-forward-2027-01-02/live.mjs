// Two mounted RFs with a downhill interconnection. The request
// marble never leaves the world or is reseeded at a seam.
import assert from 'node:assert/strict';
import {rfDecjz} from '../../booklet/library/rf-bit.mjs';
import {initPhysics,DT} from '../../m56/physics.mjs';
import {createWorld,admit,advance} from '../../booklet/shared-physics/components.mjs';
import {xyz} from '../../booklet/shared-physics/sorter.mjs';
import {mountRoute} from '../../booklet/returns/lift.mjs';
import {describeParts} from '../../booklet/m08/assembly.mjs';
import {mountedSurfaces,sourceOverhang} from './surface.mjs';
import {clearance} from '../../booklet/loop/clearance.mjs';
import {forward} from './candidate.mjs';
import {feedbackRoute as feedback} from '../../booklet/returns/guard-routes.mjs';
const poses=process.argv[3]??'0000';
const parent=rfDecjz(poses);
const withFeedback=process.argv.includes('--feedback');
await initPhysics();const world=createWorld();
try{
 const a=await parent.children[0].mountInto(world,{origin:[0,0,0]});
 const b=await parent.children[1].mountInto(world,{origin:[8,-.30,0]});
 const s=a.frames.R0,t=b.frames.READ;
 const mounted=mountedSurfaces(world,[a,b]);
 const {overhang}=sourceOverhang(mounted,s,'A/Y/S0/far');
 const relief=overhang+.00001;
 const c=forward(s,t,{lead:Number(process.argv[4]??.30),radius:Number(process.argv[5]??.135),relief,firstDrop:.025,lastDrop:.025});
 assert.equal(clearance({bodies:[...mounted,...c.bodies()],connections:c.connections}).length,0);
 const back=withFeedback?feedback(b.frames.R1,b.frames.FLIP,{lead:1.2,west:.30,relief:sourceOverhang(mounted,b.frames.R1,'B/Y/S1/far').overhang+.00001}).c:null;
 const routes=[c,...(back?[back]:[])];
 const hits=clearance({bodies:[...mounted,...routes.flatMap(r=>r.bodies())],connections:routes.flatMap(r=>r.connections)});
 assert.equal(hits.length,0,JSON.stringify(hits));
 const outerMotors=routes.map(r=>mountRoute(world,describeParts(r)));
 const rooms=[...a.rooms,...b.rooms],sorters=rooms.flatMap(r=>r.station.sorters);
 const balls=rooms.map(r=>{const {position,velocity}=r.release('helper',0);return {...admit(world,'B',position,velocity),position};});
 const planes=[['A.R0',s],...c.instances.map(i=>[i.id+'.out',c.port(i.id,'out')]),['B.R0',b.frames.R0],['B.R1',b.frames.R1],...(back?[...back.instances.map(i=>[i.id+'.out',back.port(i.id,'out')]),['B.Done',b.frames.Done]]:[])];
 const events=[];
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
       if(b===control&&port)events.push({kind:'internal',port:r.id+'/'+port,tick,position:after,velocity:Object.values(velocity)});
     });
   if(b===control)for(const [port,f] of planes){
    const axis=Math.abs(f.normal[0])>.5?0:2,sign=Math.sign(f.normal[axis]);
    if((before[axis]-f.position[axis])*sign<0&&(after[axis]-f.position[axis])*sign>=0&&
      Math.abs(after[2-axis]-f.position[2-axis])<.032&&Math.abs(after[1]-f.position[1])<.045)
      events.push({kind:'route',port,tick,position:after,velocity:Object.values(velocity)});
   }
   b.position=after;
  }
 }
 for(let i=0;i<1440;i++)step();
 const before=state(),held=rooms.map((r,i)=>r.station.b.held(r.localCells(balls[i].position)));
 assert(held.every(Boolean));assert(before.every(r=>r.settled));
 const entry=a.admissions.READ(0);
 control={...admit(world,'C',entry.position,entry.velocity),position:entry.position};
 balls.push(control);
 const terminals=['B.R0',withFeedback?'B.Done':'B.R1'];
 const duration=Number(process.argv[2]??320);
 assert(Number.isFinite(duration)&&duration>0);
 const limit=tick+Math.ceil(duration/DT);
 let stop='time limit';
 while(tick<limit){
   step();
   const exitEvent=events.find(e=>e.kind==='route'&&terminals.includes(e.port));
   if(exitEvent){stop=exitEvent.port;break;}
   if(control.position[1]<-1.5){stop='escaped';break;}
   if(tick-(events.at(-1)?.tick??1440)>Math.ceil(50/DT)){stop='no observation for 50 s';break;}
 }
 const exit=terminals.includes(stop)?{tick,position:control.position,velocity:Object.values(control.body.linvel())}:null;
 if(exit){
   // B.R0 is the Guard's Zero outlet. B.R1 or B.Done is only the
   // frontier of this partial installation. Remove at the frontier, never at
   // either end of the route. Keep the same helpers and same physical clock.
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
 console.log(JSON.stringify({poses,duration,stop,returnComplete,exit,before,held,tick,elapsed:(tick-1440)*DT,after:state(),resident:rooms.map((r,i)=>r.station.b.held(r.localCells(balls[i].position))),events,final:exit??{position:control.position,velocity:Object.values(control.body.linvel())}},null,2));
}finally{world.free()}
