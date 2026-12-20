import {createRequire} from 'node:module';
const require=createRequire(import.meta.url);
const {default:R}=await import(require.resolve('@dimforge/rapier3d-compat',{paths:[process.env.UMC_REPO??process.cwd()]}));
await R.init();
const vec=(x,y,z=0)=>({x,y,z});
function trial(bit,enabled,hz,speed,offset){
 const w=new R.World(vec(0,-9.81));w.timestep=1/hz;
 const fixed=w.createRigidBody(R.RigidBodyDesc.fixed());
 const a=bit*Math.PI/4;
 const rocker=w.createRigidBody(R.RigidBodyDesc.dynamic().setTranslation(0,.08,0)
  .setRotation({x:0,y:0,z:Math.sin(a/2),w:Math.cos(a/2)})
  .setGravityScale(0).setAngularDamping(6));
 const joint=w.createImpulseJoint(R.JointData.revolute(vec(0,.08),vec(0,0),vec(0,0,1)),fixed,rocker,true);
 joint.setLimits(-.82,.82);
 // A 90° local mount on one shaft changes the observed line slope:
 // +45+90 ≡ -45 mod 180, -45+90 = +45.
 const vane=w.createCollider(R.ColliderDesc.cuboid(.022,.002,.025)
  .setRotation({x:0,y:0,z:Math.SQRT1_2,w:Math.SQRT1_2}).setDensity(1000)
  .setSensor(!enabled).setFriction(.1).setRestitution(.05),rocker);
 const splitter=w.createCollider(R.ColliderDesc.cuboid(.002,.013,.025).setTranslation(0,.012,0).setRestitution(.05),fixed);
 const mouths=[];
 for(const sign of [-1,1]){
  for(const z of [-.014,.014]){
   mouths.push(w.createCollider(R.ColliderDesc.cuboid(.018,.002,.007)
    .setTranslation(sign*.06,-.10,z).setRestitution(.02).setFriction(.6).setDensity(200),rocker));
   for(const d of [-1,1])w.createCollider(R.ColliderDesc.cuboid(.002,.024,.007)
    .setTranslation(sign*.06+d*.018,-.078,z).setRestitution(.02).setFriction(.5).setDensity(200),rocker);
  }
 }
 let xAtRaisedFloor=null;
 const yRaisedFloor=.08+(.06-.10)*Math.SQRT1_2;
 const xRaisedCenter=bit*(.06+.10)*Math.SQRT1_2;
 const marble=w.createRigidBody(R.RigidBodyDesc.dynamic().setTranslation(offset,.13,0).setLinvel(0,-speed,0).setCcdEnabled(true));
 const ball=w.createCollider(R.ColliderDesc.ball(.009).setRestitution(.05).setFriction(.1),marble);
 let contacted=false, hitSplitter=false, receipt=null,catchTime=0, side=0, firstCross=null,minSignedAngle=Math.abs(a);
 const angle=()=>{const q=rocker.rotation();return 2*Math.atan2(q.z,q.w);};
 for(let n=0;n<hz;n++){
  const t=angle();rocker.resetTorques(true);
  rocker.addTorque(vec(0,0,-.004*t*(t*t-a*a)),true);
  w.step();
  minSignedAngle=Math.min(minSignedAngle,bit*angle());
  if(bit*angle()<=0&&firstCross===null)firstCross=(n+1)/hz;
  const contact=(other)=>{let yes=false;if(other)w.contactPair(ball,other,m=>{yes||=m.numSolverContacts()>0;});return yes;};
  contacted||=contact(vane); hitSplitter||=contact(splitter);
  const {x,y}=marble.translation();
  if(y<yRaisedFloor&&xAtRaisedFloor===null)xAtRaisedFloor=x;
  // Past the top of the physical divider plus the ball radius. Record
  // a full clearance crossing, not the first sign change of x.
  for(let i=0;i<4;i++)if(contact(mouths[i])){
   if(!side){side=i<2?-1:1;receipt={x,y,t:(n+1)/hz,exit:side};}
   if(side===(i<2?-1:1))catchTime+=1/hz;
  }
  if(y<-.05) break;
 }
 w.free();
 return {bit,enabled,hz,speed,offset,contacted,hitSplitter,receipt,catchTime,xAtRaisedFloor,xRaisedCenter,yRaisedFloor,firstCross,minSignedAngle,pass:firstCross===null&&contacted&&receipt?.exit===bit&&catchTime>.25&&!hitSplitter};
}
const rows=[];
for(const hz of [960,1920,3840])for(const enabled of [true,false])for(const bit of [-1,1])
 for(const speed of [.35,.55,.75])for(const offset of [-.002,0,.002])rows.push(trial(bit,enabled,hz,speed,offset));
console.log(JSON.stringify(rows,null,2));
