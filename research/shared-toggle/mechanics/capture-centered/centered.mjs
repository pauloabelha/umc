import {createRequire} from 'node:module';
const require=createRequire(import.meta.url);
const {default:R}=await import(require.resolve('@dimforge/rapier3d-compat',{paths:[process.env.UMC_REPO??process.cwd()]}));
await R.init();
const vec=(x,y,z=0)=>({x,y,z});
function trial(bit,enabled,hz,speed,offset,lane){
 const w=new R.World(vec(0,-9.81));w.timestep=1/hz;
 const fixed=w.createRigidBody(R.RigidBodyDesc.fixed());
 // Mirror the free carrier pose at initialization.
 const a=bit*Math.PI/4;
 const rocker=w.createRigidBody(R.RigidBodyDesc.dynamic()
  .setTranslation(0,.08,0).setRotation({x:0,y:0,z:Math.sin(a/2),w:Math.cos(a/2)})
  .setGravityScale(0).setAngularDamping(6));
 const joint=w.createImpulseJoint(R.JointData.revolute(vec(0,.08),vec(0,0),vec(0,0,1)),fixed,rocker,true);
 joint.setLimits(-.82,.82);
 const vane=w.createCollider(R.ColliderDesc.cuboid(.022,.002,.025).setDensity(1000)
  .setSensor(false).setFriction(.1).setRestitution(.05),rocker);
 const cams=[];
 for(const z of [0,.05]) for(const b of [-1,1]){
  const a=b*Math.PI/4, x=z===0?-b*.082:b*.006, y=z===0?-.098:-.038;
  const cam=w.createCollider(R.ColliderDesc.ball(.009)
   .setTranslation(Math.cos(a)*x+Math.sin(a)*y,-Math.sin(a)*x+Math.cos(a)*y,z)
   .setDensity(110).setSensor(!enabled).setRestitution(.04),rocker);
  cams.push(cam);
 }
 const splitter=w.createCollider(R.ColliderDesc.cuboid(.002,.013,.025).setTranslation(0,.012,0).setRestitution(.05),fixed);
 const marble=w.createRigidBody(R.RigidBodyDesc.dynamic().setTranslation(offset,.13,lane==="S"?0:.05).setLinvel(0,-speed,0).setCcdEnabled(true));
 const ball=w.createCollider(R.ColliderDesc.ball(.009).setRestitution(.05).setFriction(.1),marble);
 let contacted=false, hitSplitter=false, receipt=null;
 let maxPotential=0, maxSpeed=0;
 let firstCam=null, crossings=0, lastSign=bit;
 let minSignedAngle=Math.abs(a), firstCross=null;
 const angle=()=>{const q=rocker.rotation();return 2*Math.atan2(q.z,q.w);};
 for(let n=0;n<hz;n++){
  // Passive double-well potential, U = k/4 (theta² - a²)².
  // No ball observation feeds back into the carrier.
  const theta=angle();
  rocker.resetTorques(true);
  rocker.addTorque(vec(0,0,-.004*theta*(theta*theta-a*a)),true);
  w.step();
  maxPotential=Math.max(maxPotential,.004/4*(angle()**2-a**2)**2);
  maxSpeed=Math.max(maxSpeed,Math.abs(rocker.angvel().z));
  minSignedAngle=Math.min(minSignedAngle,bit*angle());
  if(bit*angle()<=0 && firstCross===null) firstCross=(n+1)/hz;
  const contact=(other)=>{let yes=false;if(other)w.contactPair(ball,other,m=>{yes||=m.numSolverContacts()>0;});return yes;};
  if(firstCam===null&&cams.some(contact))firstCam=(n+1)/hz;
  const sign=Math.sign(angle())||lastSign;if(sign!==lastSign){crossings++;lastSign=sign;}
  contacted||=contact(vane); hitSplitter||=contact(splitter);
  const {x,y}=marble.translation();
  // Past the top of the physical divider plus the ball radius. Record
  // a full clearance crossing, not the first sign change of x.
  if(!receipt && y<.015 && Math.abs(x)>.014){receipt={x,y,t:(n+1)/hz,exit:Math.sign(x)};}

 }
 const settled=bit*angle()<-.60;
 w.free();
 const captured=receipt?.exit===-bit&&!hitSplitter;
 const ordered=lane==='T'||(captured&&firstCam>receipt.t);
 return {bit,enabled,hz,speed,offset,lane,contacted,hitSplitter,receipt,minSignedAngle,firstCross,firstCam,crossings,maxPotential,maxSpeed,settled,captured,ordered,pass:enabled&&ordered&&firstCam!==null&&crossings===1&&settled};
}
const rows=[];
for(const hz of [960,1920])for(const enabled of [true,false])for(const lane of ['S','T'])for(const bit of [-1,1])
 for(const speed of [.35,.55,.75])for(const offset of [-.002,0,.002])rows.push(trial(bit,enabled,hz,speed,offset,lane));
console.log(JSON.stringify(rows,null,2));
