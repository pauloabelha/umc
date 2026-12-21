import R from '@dimforge/rapier3d-compat';
import {rad,hinge,crank,input,geometry} from './geometry.mjs';
await R.init();
const {totalTravel,holdMargin,minimumTransmission,minimumVerticalLink,crossingSideGap} = geometry;
if (!(totalTravel<=.010 && holdMargin>.00025 && minimumTransmission>=.005 &&
    minimumVerticalLink>.017 && crossingSideGap>=.001)) throw Error(JSON.stringify(geometry));
const xAxis = {x:1,y:0,z:0};
const zero = {x:0,y:0,z:0};
const minus=(a,b)=>({x:a.x-b.x,y:a.y-b.y,z:a.z-b.z});
const midpoint=(a,b)=>({x:(a.x+b.x)/2,y:(a.y+b.y)/2,z:(a.z+b.z)/2});
const location=(desc,p)=>desc.setTranslation(p.x,p.y,p.z);
const clamp=v=>Math.max(0,Math.min(1,v));
const ease=v=>clamp(v)**2*(3-2*clamp(v));
const drive=t=>totalTravel*(ease(t)-ease(t-1.5));
function worldAnchor(body,p) {
  // This is a diagnostic. Do not assume that angles stay exactly in the plane.
  const q=body.rotation(), o=body.translation();
  const x=2*(q.y*p.z-q.z*p.y), y=2*(q.z*p.x-q.x*p.z), z=2*(q.x*p.y-q.y*p.x);
  return {x:o.x+p.x+q.w*x+q.y*z-q.z*y,
    y:o.y+p.y+q.w*y+q.z*x-q.x*z,z:o.z+p.z+q.w*z+q.x*y-q.y*x};
}
function run(hz,cut) {
  const w=new R.World({x:0,y:-9.81,z:0});
  w.timestep=1/hz;
  w.integrationParameters.lengthUnit=.06;
  try {
    const frame=w.createRigidBody(location(R.RigidBodyDesc.fixed(),hinge));
    const gate=w.createRigidBody(location(R.RigidBodyDesc.dynamic().setCanSleep(false),hinge));
    w.createCollider(R.ColliderDesc.cuboid(.019,.015,.002).setTranslation(0,-.015,0).setDensity(65),gate);
    w.createCollider(R.ColliderDesc.cuboid(.058,.001,.001).setDensity(30),gate);
    const joint=w.createImpulseJoint(R.JointData.revolute(zero,zero,xAxis),frame,gate,true);
    joint.setLimits(0,1.45);
    joint.configureMotorModel(R.MotorModel.AccelerationBased);
    joint.configureMotorPosition(0,1100,35);
    const c=crank(0), s=input(0), center=midpoint(c,s);
    const carriage=w.createRigidBody(location(R.RigidBodyDesc.kinematicPositionBased(),s));
    const links=[];
    if(!cut) {
      const rod=w.createRigidBody(location(R.RigidBodyDesc.dynamic().setCanSleep(false),center));
      const turn=Math.atan2(s.z-c.z,s.y-c.y);
      w.createCollider(R.ColliderDesc.cuboid(.002,.009,.002)
        .setRotation({x:Math.sin(turn/2),y:0,z:0,w:Math.cos(turn/2)})
        .setDensity(65),rod);
      for(const [body,anchor,p] of [[gate,c,hinge],[carriage,s,s]]) {
        const a=minus(anchor,p), b=minus(anchor,center);
        const bearing=w.createImpulseJoint(R.JointData.revolute(a,b,xAxis),body,rod,true);
        bearing.setContactsEnabled(false);
        links.push([body,a,rod,b]);
      }
    }
    let angle=0, maxAngle=0, minHold=Infinity, maxPinError=0;
    const sampled=[];
    for(let i=1;i<=3*hz;i++) {
      const t=i/hz;
      carriage.setNextKinematicTranslation({x:s.x,y:s.y-drive(t),z:s.z});
      w.step();
      const q=gate.rotation();
      angle=2*Math.atan2(q.x,q.w);
      maxAngle=Math.max(maxAngle,Math.abs(angle));
      if(t>=1.25&&t<=1.50) minHold=Math.min(minHold,angle);
      const errors=links.map(([a,p,b,k])=>{
        const d=minus(worldAnchor(a,p),worldAnchor(b,k));
        return Math.hypot(d.x,d.y,d.z);
      });
      maxPinError=Math.max(maxPinError,...errors);
      if(i%(hz/20)===0) sampled.push({t,angle,travel:drive(t),errors});
    }
    const passed=cut?maxAngle<=rad(5):maxAngle<=rad(85) &&
      minHold>=rad(75) && maxPinError<=.00025 && Math.abs(angle)<=rad(5);
    return {hz,cut,passed,minHold,angle,maxAngle,maxPinError,sampled};
  } finally {w.free();}
}
console.log(JSON.stringify({geometry,runs:[960,1920].flatMap(hz=>[false,true].map(cut=>run(hz,cut)))},null,2));
