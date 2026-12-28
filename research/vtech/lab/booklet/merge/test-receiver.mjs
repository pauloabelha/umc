import {initRapier} from '../mechanisms/rapier.mjs';
// Diagnostic only: replay the measured-in-simulation M03 mouth population
// at the T10 inlet. This is not a coupled assembly or a stock qualification.
import fs from 'node:fs';
import R from '@dimforge/rapier3d-compat';
import {t10SpiralModel} from '../../m03-t10-model.mjs';
import {dt,radius} from './dynamics.mjs';
await initRapier();
const mouth=fs.readFileSync(new URL('../receipts/umc-merge-mouth.jsonl',import.meta.url),'utf8').trim().split('\n').map(JSON.parse);
const body=t10SpiralModel().physical('T-10').bodies[0];
function install(world,shape,pos,rot,fixed,handles){
 if(shape.kind==='compound'){
  for(const s of shape.children)install(world,s.shape,s.position.map((v,i)=>v+pos[i]),s.rotation,fixed,handles);
  return;
 }
 const d=shape.kind==='box'?R.ColliderDesc.cuboid(...shape.size.map(v=>v/2)):R.ColliderDesc.trimesh(Float32Array.from(shape.vertices),Uint32Array.from(shape.indices),R.TriMeshFlags.FIX_INTERNAL_EDGES);
 const c=world.createCollider(d.setTranslation(...pos).setRotation({x:rot[0],y:rot[1],z:rot[2],w:rot[3]}).setFriction(body.friction??.2).setRestitution(0).setActiveEvents(R.ActiveEvents.COLLISION_EVENTS),fixed);
 handles.push(c.handle);
}
for(const shift of [-.025,-.035,-.045])for(const continuous of [false,true]){
 for(const [index,row] of mouth.entries()){
  const w=new R.World({x:0,y:-9.81,z:0});w.timestep=dt;w.numSolverIterations=12;w.integrationParameters.lengthUnit=.1;
  const fixed=w.createRigidBody(R.RigidBodyDesc.fixed()),handles=[];
  install(w,continuous?body.shape:body.collisionShape??body.shape,[0,shift,0],body.rotation,fixed,handles);
  const e=row.event, q=new R.EventQueue(true);
  const b=w.createRigidBody(R.RigidBodyDesc.dynamic().setCcdEnabled(true).setCanSleep(false).setTranslation(...e.position).setLinvel(...e.velocity).setAngvel({x:e.spin[0],y:e.spin[1],z:e.spin[2]}));
  const marble=w.createCollider(R.ColliderDesc.ball(radius).setMass(.002).setFriction(.18).setRestitution(0).setActiveEvents(R.ActiveEvents.COLLISION_EVENTS),b);
  let prior=e.position,firstContact=null,result='timeout',steps=0,position=prior;
  for(;steps<7000;steps++){
   w.step(q);const p=b.translation();position=[p.x,p.y,p.z];
   q.drainCollisionEvents((a,c,started)=>{if(started&&firstContact===null&&(a===marble.handle||c===marble.handle))firstContact={tick:steps,position,collider:handles.indexOf(a===marble.handle?c:a)};});
   if(prior[0]<=.06&&position[0]>.06&&position[2]>.038&&position[2]<.082&&position[1]>shift-.14&&position[1]<shift-.09){result='out';break;}
   if(position[1]<-.3||Math.abs(position[0])>.25||Math.abs(position[2])>.25){result='escape';break;}
   prior=position;
  }
  console.log(JSON.stringify({shift,continuous,index,side:row.side,positionIn:e.position,velocityIn:e.velocity,spinIn:e.spin,result,steps,firstContact,position}));
  q.free();w.free();
 }
}
