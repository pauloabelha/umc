import { createRequire } from 'node:module';
const require = createRequire(import.meta.url);
const {default:R} = await import(require.resolve('@dimforge/rapier3d-compat', {paths: [process.env.UMC_REPO ?? process.cwd()]}));
await R.init();
const vec=(x=0,y=0,z=0)=>({x,y,z});
const limit=.30, stable=.25;
const damping=15;
const removeOpposite = process.env.ROCKER_REMOVE_OPPOSITE === '1';
const removeStop = process.env.ROCKER_REMOVE_STOP === "1";
const dtSet=[1/960,1/1920,1/3840];
const getAngle=r=>2*Math.atan2(r.rotation().z,r.rotation().w);
function trial({side,z,speed,offset,dt,cam}) {
  const w=new R.World(vec(0,-9.81,0));
  w.timestep=dt;
  const base=w.createRigidBody(R.RigidBodyDesc.fixed());
  const rocker=w.createRigidBody(R.RigidBodyDesc.dynamic().setRotation({x:0,y:0,z:Math.sin(side*stable/2),w:Math.cos(side*stable/2)}).setGravityScale(0));
  w.createCollider(R.ColliderDesc.ball(.012).setDensity(400).setSensor(true),rocker);
  const joint=w.createImpulseJoint(R.JointData.revolute(vec(),vec(),vec(0,0,1)),base,rocker,true);
  // Joint limits use the common frame's absolute angle.
  if(!removeStop) joint.setLimits(-limit,limit);
  rocker.setAngularDamping(damping);
  const colliders=[];
  for(const lane of [-.027,.027]) for(const sign of [-1,1]) {
    const desc=R.ColliderDesc.ball(.006).setTranslation(sign*.034,0,lane).setDensity(120).setRestitution(.10);
    if(removeOpposite && sign!==side) desc.setSensor(true);
    if(cam) colliders.push({c:w.createCollider(desc,rocker),sign,lane});
  }
  const marble=w.createRigidBody(R.RigidBodyDesc.dynamic().setTranslation(side*.040+offset,.035,z).setLinvel(0,-speed,0).setCcdEnabled(true));
  const sphere=w.createCollider(R.ColliderDesc.ball(.009).setDensity(1000).setFriction(.15).setRestitution(.10),marble);
  const trace=[];
  let contacts=0,crosses=0,prev=side,angle=getAngle(rocker),firstCross=null;
  for(let n=0;n<Math.ceil(.5/dt);n++){
    // Passive, state-only double well: torque = -dU/dtheta; no marble/time observer.
    rocker.resetTorques(true);
    rocker.addTorque(vec(0,0,-.011*angle*(angle*angle-stable*stable)),true);
    w.step();
    const contact=[];
    for(const {c,sign,lane} of colliders) w.contactPair(sphere,c,m=>{if(m.numSolverContacts()>0)contact.push({sign,lane});});
    if(contact.length)contacts++;
    angle=getAngle(rocker);
    const omega=rocker.angvel().z;
    const inertia = rocker.principalInertia().z;
    trace.push({t:(n+1)*dt,angle,omega,inertia,energy:.5*inertia*omega**2+.011/4*(angle**2-stable**2)**2,height:marble.translation().y,nearStop:Math.abs(angle)>.29,contact});
    const sign=Math.sign(angle)||prev;
    if(sign!==prev){crosses++;firstCross??=(n+1)*dt;}
    prev=sign;
  }
  const height=marble.translation().y;
  const pass=contacts>0 && crosses===1 && angle*side<-.18 && height<-.10;
  w.free();
  return {side,z,speed,offset,dt,cam,contacts,crosses,firstCross,angle,height,pass,trace};
}
const runs=[];
for(const dt of dtSet)for(const z of [-.027,.027])for(const side of [-1,1])
  runs.push(trial({side,z,speed:.75,offset:0,dt,cam:true}));
console.log(JSON.stringify({backend:'Rapier 0.20.0',damping,removeOpposite,removeStop,runs}));
