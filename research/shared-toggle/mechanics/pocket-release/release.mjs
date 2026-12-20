import {createRequire} from 'node:module';
const require=createRequire(import.meta.url);
const {default:R}=await import(require.resolve('@dimforge/rapier3d-compat',{paths:[process.env.UMC_REPO??process.cwd()]}));
await R.init();
const V=(x,y,z=0)=>({x,y,z}), rot=a=>({x:0,y:0,z:Math.sin(a/2),w:Math.cos(a/2)});
const a=Math.PI/4;
function run(b,hz,on,lever,offset){
 const w=new R.World(V(0,-9.81));w.timestep=1/hz;
 const base=w.createRigidBody(R.RigidBodyDesc.fixed());
 const arm=w.createRigidBody(R.RigidBodyDesc.dynamic().setRotation(rot(b*a)).setGravityScale(0).setAngularDamping(5));
 const j=w.createImpulseJoint(R.JointData.revolute(V(0,0),V(0,0),V(0,0,1)),base,arm,true);
 j.setLimits(-.83,.83);
 const cups=[];
 for(const s of [-1,1]){
  const x=s*lever;
  for(const z of [-.011,.011]) cups.push(w.createCollider(R.ColliderDesc.cuboid(.018,.002,.007)
   .setTranslation(x,0,z).setDensity(200).setFriction(.5),arm));
  for(const d of [-1,1])cups.push(w.createCollider(R.ColliderDesc.cuboid(.002,.024,.018)
   .setTranslation(x+d*.018,.022,0).setDensity(200).setFriction(.5),arm));
 }
 // Stationary fingers rise through the longitudinal slot as the cup
 // descends, offering a slope away from the moving pocket.
 const fingers=[];
 for(const side of [-1,1]) {
  const tilt=-.54;
  fingers.push(w.createCollider(R.ColliderDesc.cuboid(.024,.0015,.031)
   .setTranslation(side*.056,-.033,.026)
   .setRotation({x:-Math.sin(tilt/2),y:0,z:0,w:Math.cos(tilt/2)})
   .setSensor(!on).setFriction(.06),base));
 }
 // Seed the marble inside the raised pocket, without incoming kinetic energy.
 // This is not a state-blind entry test.
 const x=b*lever+offset,y=.017;
 const start=V(Math.cos(b*a)*x-Math.sin(b*a)*y,Math.sin(b*a)*x+Math.cos(b*a)*y);
 const m=w.createRigidBody(R.RigidBodyDesc.dynamic().setTranslation(...[start.x,start.y,0]).setCcdEnabled(true));
 const ball=w.createCollider(R.ColliderDesc.ball(.009).setDensity(1000).setFriction(.5).setRestitution(.01),m);
 let prev=b, switches=0,contact=0,first=null,newSideTime=0,lastTouch=null,firstFinger=null,firstArmFinger=null,release=null;
 const angle=()=>{const q=arm.rotation();return 2*Math.atan2(q.z,q.w);};
 for(let n=0;n<hz*2;n++){
  const t=angle();arm.resetTorques(true);arm.addTorque(V(0,0,-.004*t*(t*t-a*a)),true);
  w.step();
  let touch=false;for(const c of cups)w.contactPair(ball,c,p=>{touch||=p.numSolverContacts()>0;});if(touch){contact++;lastTouch=(n+1)/hz;}
  for (const f of fingers) w.contactPair(ball,f,p=>{if(p.numSolverContacts())firstFinger??=(n+1)/hz;});
  for(const f of fingers)for(const c of cups)w.contactPair(c,f,p=>{if(p.numSolverContacts())firstArmFinger??=(n+1)/hz;});
  if(Math.abs(m.translation().z)>.030&&!touch&&release===null) release=(n+1)/hz;
  const v=angle(),sign=Math.sign(v)||prev;if(prev!==sign){switches++;first??={time:(n+1)/hz,drop:start.y-m.translation().y};}
  if(b*v<-.6)newSideTime++;prev=sign;
 }
 const settled=b*angle()<-.6&&Math.abs(arm.angvel().z)<.1;
 const result={b,hz,on,lever,offset,switches,first,firstFinger,firstArmFinger,release,lastTouch,contactTime:contact/hz,finalAngle:angle(),finalMarble:m.translation(),settled,newSideTime:newSideTime/hz,pass:switches===1&&settled&&firstFinger>first?.time&&release>firstFinger&&lastTouch<1.8};
 w.free();return result;
}
const runs=[];
for(const hz of [960,1920,3840])for(const on of [true,false])for(const b of [-1,1])
 for(const lever of [.06])for(const offset of [-.002,0,.002])runs.push(run(b,hz,on,lever,offset));
console.log(JSON.stringify(runs,null,2));
