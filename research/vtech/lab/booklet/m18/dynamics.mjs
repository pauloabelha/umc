import {initRapier} from '../mechanisms/rapier.mjs';
// Candidate M-18 physics: a passive tilted load tray, one inlet and one outlet.
// All dimensions/weights are unmeasured hypotheses, not stock certification.
import R from '@dimforge/rapier3d-compat';

export const pitch=.04, DT=1/960, radius=.25;
export const nominal=Object.freeze({balance:2.65,offset:.7,balanceY:-.45,tilt:1.2,lip:.20,damping:.2,friction:.16,dropHeight:.95,receiver:false,receiverY:-2.1,receiverWidth:1.1});
const rot=a=>({x:0,y:0,z:Math.sin(a/2),w:Math.cos(a/2)});
export function trayProfile(p){return [[-1.25,.32,.35],[-.72,.17,.43],[-.15,.02,.51],[.45,-.10,.58],[.86,-.11,.58],[1.13,.03,.52],[1.25,p.lip,.38]];}
export async function createM18(options={}){
 await initRapier();
 const p={...nominal,...options},world=new R.World({x:0,y:-9.81,z:0});world.timestep=DT;world.integrationParameters.lengthUnit=.1;world.numSolverIterations=12;
 const fixed=world.createRigidBody(R.RigidBodyDesc.fixed());
 const tray=world.createRigidBody(R.RigidBodyDesc.dynamic().setCanSleep(false).setAngularDamping(p.damping).setCcdEnabled(true));
 const geometry=[];
 function box(owner,c,h,a=0,mass=0){const d=R.ColliderDesc.cuboid(...h.map(v=>v*pitch)).setTranslation(...c.map(v=>v*pitch)).setRotation(rot(a)).setFriction(p.friction).setRestitution(0);if(mass)d.setMass(mass);world.createCollider(d,owner);geometry.push({center:c,half:h,angle:a,moving:owner===tray});}
 const profile=trayProfile(p);
 if(p.smooth){
  // Same profile; adjacent segments now share exact edges instead of overlapping boxes.
  const vertices=[],indices=[];
  for(const [x,y,w] of profile)vertices.push(x,y+.39,-w,x,y,-w,x,y,w,x,y+.39,w);
  for(let i=0;i<profile.length-1;i++)for(let j=0;j<3;j++){const a=4*i+j,b=a+4;indices.push(a+1,b,a,b+1,b,a+1);}
  const mesh=R.ColliderDesc.trimesh(new Float32Array(vertices.map(x=>x*pitch)),new Uint32Array(indices),R.TriMeshFlags.FIX_INTERNAL_EDGES).setMass(0).setFriction(p.friction).setRestitution(0);
  world.createCollider(mesh,tray);geometry.push({moving:true,vertices,indices});
 }
 for(let i=0;i<profile.length-1;i++){
  const [x,y,w]=profile[i],[X,Y,W]=profile[i+1],angle=Math.atan2(Y-y,X-x),length=Math.hypot(X-x,Y-y);
  if(!p.smooth)box(tray,[(x+X)/2,(y+Y)/2-.035,0],[length/2+.008,.035,(w+W)/2],angle,.00004);
  if(!p.smooth)for(const s of [-1,1])box(tray,[(x+X)/2,(y+Y)/2+.19,s*(w+W)/2],[length/2+.016,.20,.035],angle,.00004);
  if(p.smooth)for(const [cx,cy,cz] of [[(x+X)/2,(y+Y)/2-.035,0],...[-1,1].map(s=>[(x+X)/2,(y+Y)/2+.19,s*(w+W)/2])])world.createCollider(R.ColliderDesc.ball(.03*pitch).setTranslation(cx*pitch,cy*pitch,cz*pitch).setSensor(true).setMass(.00004),tray);
 }
 // The effective center of mass models the unknown empty tray balance.
 // It is fixed to the tray, never changed between arrivals.
 world.createCollider(R.ColliderDesc.ball(.04*pitch).setTranslation(-p.offset*pitch,p.balanceY*pitch,0).setSensor(true).setMass(p.balance*.002),tray);
 const j=world.createImpulseJoint(R.JointData.revolute({x:0,y:0,z:0},{x:0,y:0,z:0},{x:0,y:0,z:1}),fixed,tray,true);j.setLimits(-p.tilt,0);
 if(p.receiver && !p.omitReceiver){
  // A T-08-family descending receiver hypothesis, separate from the tray.
  // Its endpoint is the test outlet; only a real crossing of that endpoint counts.
  const a=[.05,p.receiverY,0],b=[4,p.receiverY-.85,0],dx=b[0]-a[0],dy=b[1]-a[1],ang=Math.atan2(dy,dx),L=Math.hypot(dx,dy);
  box(fixed,[(a[0]+b[0])/2,(a[1]+b[1])/2-.035,0],[L/2,.035,p.receiverWidth/2],ang);
  for(const sign of [-1,1])box(fixed,[(a[0]+b[0])/2,(a[1]+b[1])/2+.35,sign*p.receiverWidth/2],[L/2,.35,.04],ang);
 }
 const balls=[],events=[];let tick=0;
 const position=b=>{const q=b.translation();return[q.x/pitch,q.y/pitch,q.z/pitch];};
 const state=b=>({velocityMps:[...Object.values(b.linvel())],spinRadPerSecond:[...Object.values(b.angvel())],orientation:{...b.rotation()}});
 const angle=()=>{const q=tray.rotation();return 2*Math.atan2(q.z,q.w);};
 function drop(type='ordinary',offset=0){const b=world.createRigidBody(R.RigidBodyDesc.dynamic().setCanSleep(false).setTranslation(-1.0*pitch,p.dropHeight*pitch,offset*pitch).setCcdEnabled(true));world.createCollider(R.ColliderDesc.ball(radius*pitch).setMass(.002*(type==='metal'?2:1)).setFriction(p.friction).setRestitution(0),b);balls.push({id:balls.length,type,b,exit:null});events.push({kind:'arrival',id:balls.length-1,tick});}
 function step(){world.step();tick++;for(const item of balls){if(!item.b||item.exit)continue;const q=position(item.b);if(p.receiver?q[0]>4:q[1]<-1.65){item.exit={tick,position:q,...state(item.b),correct:p.receiver?q[1]>p.receiverY-1.05&&q[1]<p.receiverY-.3&&Math.abs(q[2])<p.receiverWidth/2:q[0]>.15&&q[0]<3&&Math.abs(q[2])<.75};events.push({kind:'release',id:item.id,...item.exit});}if(!item.exit&&q[1]<-5){item.exit={tick,position:q,...state(item.b),correct:false};events.push({kind:'escape',id:item.id,...item.exit});}}}
 return {p,geometry,drop,step,get trayPose(){return {position:position(tray),rotation:Object.values(tray.rotation())}},get tick(){return tick},get angle(){return angle()},get angularVelocity(){return tray.angvel().z},get balls(){return balls.map(({id,type,b,exit})=>({id,type,position:b?position(b):null,exit}));},get events(){return events.slice()},clearExited(){for(const item of balls)if(item.b&&item.exit?.correct){world.removeRigidBody(item.b);item.b=null;}},dispose(){world.free();}};
}
