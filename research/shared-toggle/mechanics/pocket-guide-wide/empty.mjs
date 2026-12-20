import {createRequire} from 'node:module';
const require=createRequire(import.meta.url);
const {default:R}=await import(require.resolve('@dimforge/rapier3d-compat',{paths:[process.env.UMC_REPO??process.cwd()]}));
await R.init();
const V=(x,y,z=0)=>({x,y,z}), rot=a=>({x:0,y:0,z:Math.sin(a/2),w:Math.cos(a/2)});
const clearance=.007-(.0015+Math.sin(.55)*.0013+Math.cos(.55)*.0025);
const rows=[];
for(const hz of [960,1920,3840])for(const dir of [-1,1]){
 const w=new R.World(V(0,-9.81));w.timestep=1/hz;w.lengthUnit=.1;
 const base=w.createRigidBody(R.RigidBodyDesc.fixed());
 const arm=w.createRigidBody(R.RigidBodyDesc.dynamic().setRotation(rot(-dir*.825)).setGravityScale(0));
 const joint=w.createImpulseJoint(R.JointData.revolute(V(0,0),V(0,0),V(0,0,1)),base,arm,true);
 joint.setLimits(-.83,.83);
 joint.configureMotorVelocity(dir*.8,1);
 const cups=[];
 for(const s of [-1,1]){
  for(const z of [-.014,.014]) cups.push(w.createCollider(R.ColliderDesc.cuboid(.018,.002,.007)
   .setTranslation(s*.06,0,z).setDensity(200).setFriction(.5),arm));
  for(const d of [-1,1])for(const z of [-.014,.014])cups.push(w.createCollider(R.ColliderDesc.cuboid(.002,.024,.007)
   .setTranslation(s*.06+d*.018,.022,z).setDensity(200).setFriction(.5),arm));
 }
 const fingers=[-1,1].map(s=>w.createCollider(R.ColliderDesc.cuboid(.004,.0013,.0025)
   .setTranslation(s*.054,-.05,-.0015)
   .setRotation({x:Math.sin(.55/2),y:0,z:0,w:Math.cos(.55/2)})
   .setFriction(.06),base));
 let min=Infinity,max=-Infinity,firstContact=null;
 for(let n=0;n<5*hz;n++){
  w.step();const r=arm.rotation(),theta=2*Math.atan2(r.z,r.w);
  min=Math.min(min,theta);max=Math.max(max,theta);
  for(const a of cups)for(const b of fingers)w.contactPair(a,b,p=>{if (p.numSolverContacts())firstContact??=(n+1)/hz;});
 }
 const pass=clearance>=.0025&&min<-.82&&max>.82&&firstContact===null;
 rows.push({hz,dir,min,max,firstContact,pass});w.free();
}
console.log(JSON.stringify({clearance,rows},null,2));
if(rows.some(r=>!r.pass))process.exitCode=1;
