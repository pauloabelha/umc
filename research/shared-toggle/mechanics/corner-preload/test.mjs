import {createRequire} from 'node:module';
const require=createRequire(import.meta.url);
const {default:R}=await import(require.resolve('@dimforge/rapier3d-compat',{paths:[process.env.UMC_REPO??process.cwd()]}));
await R.init();
const V=(x,y,z=0)=>({x,y,z}), rot=a=>({x:0,y:0,z:Math.sin(a/2),w:Math.cos(a/2)});
const a=Math.PI/4;
function run(b,hz,pose){
 const w=new R.World(V(0,-9.81));w.timestep=1/hz;w.lengthUnit=.1;
 const base=w.createRigidBody(R.RigidBodyDesc.fixed());
 const arm=w.createRigidBody(R.RigidBodyDesc.dynamic().setTranslation(0,.08,0).setRotation(rot(b*a)).setGravityScale(0).setAngularDamping(6));
 const j=w.createImpulseJoint(R.JointData.revolute(V(0,.08),V(0,0),V(0,0,1)),base,arm,true);
 j.setLimits(-.82,.82);
 const cups=[];
 for(const sign of [-1,1])for(const z of [-.014,.014]){
  cups.push(w.createCollider(R.ColliderDesc.cuboid(.018,.002,.007).setTranslation(sign*.06,-.10,z).setRestitution(.02).setFriction(.6).setDensity(200),arm));
  for(const d of [-1,1])cups.push(w.createCollider(R.ColliderDesc.cuboid(.002,.024,.007).setTranslation(sign*.06+d*.018,-.078,z).setRestitution(.02).setFriction(.5).setDensity(200),arm));
 }
 const x=b*(pose==='corner'?.0495:.06),y=pose==='corner'?-.0925:-.083;
 const start=V(Math.cos(b*a)*x-Math.sin(b*a)*y,.08+Math.sin(b*a)*x+Math.cos(b*a)*y);
 const m=w.createRigidBody(R.RigidBodyDesc.dynamic().setTranslation(start.x,start.y,0).setCcdEnabled(true));
 const density=Number(process.env.BALL_DENSITY??1000);
 const ball=w.createCollider(R.ColliderDesc.ball(.009).setDensity(density).setFriction(.1).setRestitution(.05),m);
 const weight=density*(4/3)*Math.PI*.009**3*9.81;
 const trace=[];
 let prev=b, switches=0,contact=0,first=null,newSideTime=0;
 const angle=()=>{const q=arm.rotation();return 2*Math.atan2(q.z,q.w);};
 for(let n=0;n<hz*2;n++){
  const t=angle();arm.resetTorques(true);arm.addTorque(V(0,0,-.004*t*(t*t-a*a)),true);
  w.step();
  let touch=false;for(const c of cups)w.contactPair(ball,c,p=>{touch||=p.numSolverContacts()>0;});if(touch)contact++;
  const v=angle(),sign=Math.sign(v)||prev;if(prev!==sign){switches++;first??={time:(n+1)/hz,drop:start.y-m.translation().y};}
  if(b*v<-.6)newSideTime++;prev=sign;
  trace.push({t:(n+1)/hz,angle:v,omega:arm.angvel().z,pos:m.translation(),pivot:arm.translation(),touch});
 }
 const settled=b*angle()<-.6&&Math.abs(arm.angvel().z)<.1;
 const result={b,hz,pose,density,trace,start,initialGravityMoment:-weight*start.x,idealWorkToMidpoint:weight*(start.y-.08-y),switches,first,contactTime:contact/hz,finalAngle:angle(),finalMarble:m.translation(),settled,newSideTime:newSideTime/hz,pass:switches===1&&settled};
 w.free();return result;
}
const runs=[];
for(const hz of [960,1920,3840])for(const pose of ['corner','prior-preload'])
 for(const b of [-1,1])runs.push(run(b,hz,pose));
console.log(JSON.stringify(runs));
