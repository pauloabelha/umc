import R from '@dimforge/rapier3d-compat';
import {rad,hinge,crank,input,geometry} from '../lift-captive-link/geometry.mjs';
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
const period=5.5;
const height=t=>.205*(ease((t-.4)/2)-ease((t-3.6)/1.5));
const inHold=t=>t>=.25&&t<=.4 ? 0 : t>=5.2&&t<=5.4 ? 1 : -1;
const followerHalf=.002, padHalf=.002, mountOffset=.004;
const depression=totalTravel+.0001;
const motionLimit=.0092;
const eps=.00025;
const usePreload = process.argv.includes('--preload');
const returnSpring = {preload:.01281,stiffness:.25,damping:.015};
function impulse(w,a,b,vertical=false) {
  let total=0;
  w.contactPair(a,b,m=>{
    if(vertical && Math.abs(m.normal().y)<.9) return;
    for(let j=0;j<m.numContacts();j++) total+=Math.max(0,m.contactImpulse(j));
  });
  return total;
}
function worldAnchor(body,p) {
  // This is a diagnostic. Do not assume that angles stay exactly in the plane.
  const q=body.rotation(), o=body.translation();
  const x=2*(q.y*p.z-q.z*p.y), y=2*(q.z*p.x-q.x*p.z), z=2*(q.x*p.y-q.y*p.x);
  return {x:o.x+p.x+q.w*x+q.y*z-q.z*y,
    y:o.y+p.y+q.w*y+q.z*x-q.x*z,z:o.z+p.z+q.w*z+q.x*y-q.y*x};
}
function run(hz,mode) {
  const w=new R.World({x:0,y:-9.81,z:0});
  w.timestep=1/hz;
  w.integrationParameters.lengthUnit=.06;
  try {
    const frame=w.createRigidBody(location(R.RigidBodyDesc.fixed(),hinge));
    const gate=w.createRigidBody(location(R.RigidBodyDesc.dynamic().setCanSleep(false),hinge));
    const blade=w.createCollider(R.ColliderDesc.cuboid(.019,.015,.002).setTranslation(0,-.015,0).setDensity(65),gate);
    const shaft=w.createCollider(R.ColliderDesc.cuboid(.058,.001,.001).setDensity(30),gate);
    const joint=w.createImpulseJoint(R.JointData.revolute(zero,zero,xAxis),frame,gate,true);
    joint.setLimits(0,1.45);
    joint.configureMotorModel(R.MotorModel.AccelerationBased);
    joint.configureMotorPosition(0,1100,35);
    const c=crank(0), s=input(0), center=midpoint(c,s);
    const carriage=w.createRigidBody(location(R.RigidBodyDesc.dynamic().setCanSleep(false),s));
    const guide=w.createImpulseJoint(R.JointData.prismatic(
      minus(s,hinge),zero,{x:0,y:1,z:0}),frame,carriage,true);
    guide.setLimits(-motionLimit,0);
    if(!usePreload) {
      guide.configureMotorModel(R.MotorModel.AccelerationBased);
      guide.configureMotorPosition(.001,1100,35);
    }
    const follower=w.createCollider(R.ColliderDesc.cuboid(.004,followerHalf,.004)
      .setTranslation(0,mountOffset,0).setMass(.001),carriage);
    const padBase=s.y+mountOffset+followerHalf+padHalf-depression;
    const tray=w.createRigidBody(R.RigidBodyDesc.kinematicPositionBased()
      .setTranslation(s.x,padBase+.205,s.z));
    const pad=w.createCollider(R.ColliderDesc.cuboid(.005,padHalf,.005)
      .setSensor(mode==='pad-cut'),tray);
    let rodCollider=null;
    const links=[];
    if(mode!=='rod-cut') {
      const rod=w.createRigidBody(location(R.RigidBodyDesc.dynamic().setCanSleep(false),center));
      const turn=Math.atan2(s.z-c.z,s.y-c.y);
      rodCollider=w.createCollider(R.ColliderDesc.cuboid(.002,.009,.002)
        .setRotation({x:Math.sin(turn/2),y:0,z:0,w:Math.cos(turn/2)})
        .setDensity(65),rod);
      for(const [body,anchor,p] of [[gate,c,hinge],[carriage,s,s]]) {
        const a=minus(anchor,p), b=minus(anchor,center);
        const bearing=w.createImpulseJoint(R.JointData.revolute(a,b,xAxis),body,rod,true);
        bearing.setContactsEnabled(false);
        links.push([body,a,rod,b]);
      }
    }
    const reads=Array.from({length:4},()=>({minAngle:Infinity,minStroke:Infinity,maxImpulse:0}));
    let maxAngle=0, maxPinError=0, maxStroke=0, maxOverlap=0, outsideAngle=0, outsideStroke=0;
    let minAwayGap=Infinity, wrongImpulse=0, peakImpulse=0;
    const sampled=[];
    for(let i=1;i<=3*period*hz;i++) {
      const t=i/hz, phase=t%period;
      const h=t<=period ? height(phase)+.205*(1-ease(t/.20)) : height(phase);
      tray.setNextKinematicTranslation({x:s.x,y:padBase+h,z:s.z});
      let returnForce = 0;
      if(usePreload) {
        const compression = s.y - carriage.translation().y;
        returnForce = returnSpring.preload + returnSpring.stiffness * compression
          - returnSpring.damping * carriage.linvel().y;
        carriage.resetForces(false);
        carriage.addForce({x:0,y:returnForce,z:0},true);
      }
      w.step();
      // First whole cycle positions and settles the passive assembly.
      if(t<=period) continue;
      const q=gate.rotation();
      const angle=2*Math.atan2(q.x,q.w);
      const stroke=s.y-carriage.translation().y;
      const push=impulse(w,pad,follower,true);
      const gap=pad.translation().y-padHalf-follower.translation().y-followerHalf;
      peakImpulse=Math.max(peakImpulse,push);
      maxAngle=Math.max(maxAngle,Math.abs(angle));
      maxStroke=Math.max(maxStroke,stroke);
      if(mode!=='pad-cut') maxOverlap=Math.max(maxOverlap,-gap);
      if(h>=.010) {
        outsideAngle=Math.max(outsideAngle,Math.abs(angle));
        outsideStroke=Math.max(outsideStroke,Math.abs(stroke));
      }
      if(h>=.015) minAwayGap=Math.min(minAwayGap,gap);
      wrongImpulse=Math.max(wrongImpulse,...[blade,shaft,rodCollider].filter(Boolean)
        .flatMap(part=>[impulse(w,pad,part), part===rodCollider?impulse(w,follower,part):0]));
      const errors=links.map(([a,p,b,k])=>{
        const d=minus(worldAnchor(a,p),worldAnchor(b,k));
        return Math.hypot(d.x,d.y,d.z);
      });
      maxPinError=Math.max(maxPinError,...errors);
      const window=inHold(phase);
      if(window>=0) {
        const r=reads[2*(Math.floor(t/period)-1)+window];
        r.minAngle=Math.min(r.minAngle,angle);
        r.minStroke=Math.min(r.minStroke,stroke);
        r.maxImpulse=Math.max(r.maxImpulse,push);
      }
      if(i%(hz/20)===0) sampled.push({t,h,angle,stroke,push,gap,errors,...(usePreload?{returnForce}: {})});
    }
    const common=outsideAngle<=rad(5)&&outsideStroke<=eps&&maxPinError<=eps
      &&maxOverlap<=eps&&minAwayGap>0&&wrongImpulse===0&&maxStroke<=motionLimit;
    const driven=reads.every(r=>r.maxImpulse>1e-7&&r.minStroke>=.0085);
    const passed=common&&(mode==='pad-cut'? peakImpulse===0&&maxAngle<=rad(5)&&maxStroke<=eps
      :mode==='rod-cut'? driven&&maxAngle<=rad(5)
      :driven&&maxAngle<=rad(85)&&reads.every(r=>r.minAngle>=rad(75)));
    return {hz,mode,passed,reads,maxAngle,maxPinError,maxStroke,maxOverlap,
      outsideAngle,outsideStroke,minAwayGap,wrongImpulse,peakImpulse,sampled};
  } finally {w.free();}
}
console.log(JSON.stringify([960,1920].flatMap(hz=>
  ['solid','pad-cut','rod-cut'].map(mode=>run(hz,mode))),null,2));
