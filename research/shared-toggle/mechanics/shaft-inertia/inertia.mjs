import {createRequire} from 'node:module';
const require=createRequire(import.meta.url);
const {default:R}=await import(require.resolve('@dimforge/rapier3d-compat',{paths:[process.env.UMC_REPO??process.cwd()]}));
await R.init();
const V=(x,y,z=0)=>({x,y,z}), q=a=>({x:0,y:0,z:Math.sin(a/2),w:Math.cos(a/2)});
const stop=Math.PI/4, centers=[-.065,.065];
function run(hz,density,near,shared,extractorActive,target=null){
 const w=new R.World(V(0,-9.81));w.lengthUnit=.1;w.timestep=1/hz;
 const base=w.createRigidBody(R.RigidBodyDesc.fixed());
 const body=(z,s)=>{
  const arm=w.createRigidBody(R.RigidBodyDesc.dynamic().setTranslation(0,.08,z)
    .setRotation(q(s*stop)).setGravityScale(0).setAngularDamping(6));
  w.createImpulseJoint(R.JointData.revolute(V(0,.08,z),V(0,0),V(0,0,1)),base,arm,true).setLimits(-.82,.82);
  return arm;
 };
 const main=body(0,near), far=shared?main:body(centers[1],near);
 const rods=[];
 for(const [arm,z,len] of shared?[[main,0,.039]]:[[main,-.029,.010],[far,-.036,.010]]){
  // Round rod physically occupies only the span between vane centers; the
  // uncoupled rod segments are separated (no joint or control link).
  rods.push(w.createCollider(R.ColliderDesc.cylinder(len,.002).setTranslation(0,0,z)
   .setRotation({x:Math.SQRT1_2,y:0,z:0,w:Math.SQRT1_2}).setDensity(1000),arm));
 }
 const shafts=[main,far];
 const vanes=[null,w.createCollider(R.ColliderDesc.cuboid(.022,.002,.025)
  .setTranslation(0,0,shared?centers[1]:0).setRotation(q(Math.PI/2))
  .setDensity(1000).setFriction(.1).setRestitution(.05),far)];
 const cups=[];
 for(const side of [-1,1])for(const zOffset of [-.013,.013]){
  const x=side*.06,z=centers[0]+zOffset;
  cups.push(w.createCollider(R.ColliderDesc.cuboid(.018,.002,.007)
   .setTranslation(x,0,z).setDensity(200).setFriction(.5),main));
  for(const d of [-1,1])cups.push(w.createCollider(R.ColliderDesc.cuboid(.002,.024,.007)
   .setTranslation(x+d*.018,.022,z).setDensity(200).setFriction(.5),main));
 }
 const fingers=[-1,1].map(side=>w.createCollider(R.ColliderDesc.ball(.002)
  .setTranslation(side*.054,.08-.05,centers[0]-.0015)
  .setSensor(!extractorActive).setFriction(.06),base));
 // Parallel-axis correction from measured center of mass to z pivot.
 const axial=()=>{main.recomputeMassPropertiesFromColliders();const c=main.localCom();
  return main.effectiveAngularInertia().m33+main.mass()*(c.x*c.x+c.y*c.y);};
 const before=axial();
 if(target!==null){
  if(!(target>before))throw Error('invalid directed inertia difference');
  main.setAdditionalMassProperties(0,V(0,0),V(0,0,target-before),q(0),true);
 }
 const inertia=axial();
 if(target!==null&&Math.abs(inertia-target)>1e-4*target)throw Error(`match failed ${before} ${target} ${inertia}`);
 let travelMin=Infinity,travelMax=-Infinity;
 const ang=near*stop,x=near*.06,y=.017;
 const writer=w.createRigidBody(R.RigidBodyDesc.dynamic()
   .setTranslation(Math.cos(ang)*x-Math.sin(ang)*y,.08+Math.sin(ang)*x+Math.cos(ang)*y,centers[0]).setCcdEnabled(true));
 const writerBall=w.createCollider(R.ColliderDesc.ball(.009).setDensity(density).setFriction(.5).setRestitution(.01),writer);
 const writerMass=writer.mass();
 const wells=centers.map(z=>[-1,1].map(s=>{
  for(const d of [-1,1])w.createCollider(R.ColliderDesc.cuboid(.002,.012,.022).setTranslation(s*.068+d*.026,-.008,z),base);
  return w.createCollider(R.ColliderDesc.cuboid(.026,.002,.022)
   .setTranslation(s*.068,-.014,z).setRestitution(.02).setFriction(.6),base);
 }));
 const blockers=centers.map(z=>w.createCollider(R.ColliderDesc.cuboid(.002,.013,.025).setTranslation(0,.012,z),base));
 const angle=arm=>{const r=arm.rotation();return 2*Math.atan2(r.z,r.w);};
 const rows=[], angleRange=[Infinity,Infinity];
 function launch(i){
  const z=centers[i], marble=w.createRigidBody(R.RigidBodyDesc.dynamic().setTranslation(0,.13,z).setLinvel(0,-.55,0).setCcdEnabled(true));
  const ball=w.createCollider(R.ColliderDesc.ball(.009).setDensity(density).setRestitution(.05).setFriction(.1),marble);
  rows.push({i,ball,mass:marble.mass(),cross:false,receipt:null,block:false,seconds:0,vane:false});
 }
 let nearCross=0,farCross=0,firstNear=null,lastWriterTouch=null,previousNear=near,previousFar=near,atRead=null,firstFinger=null,release=null,firstObstruction=null;
 const readTick=Math.round(1.2*hz);
 for(let n=0;n<Math.round(2.2*hz);n++){
  if(n===readTick){atRead={near:angle(main),far:angle(far),nearVel:main.angvel().z,farVel:far.angvel().z};launch(1);}
  for(const arm of new Set(shafts)){
   const t=angle(arm);
   arm.resetTorques(true);arm.addTorque(V(0,0,-.004*t*(t*t-stop*stop)),true);
  }
  w.step();
  const thisAngle=angle(main);travelMin=Math.min(travelMin,thisAngle);travelMax=Math.max(travelMax,thisAngle);
  const sn=Math.sign(angle(main))||previousNear,sf=Math.sign(angle(far))||previousFar;
  if(sn!==previousNear){nearCross++;firstNear??=(n+1)/hz;}
  if(sf!==previousFar)farCross++;
  previousNear=sn;previousFar=sf;
  let touching=false;
  for(const c of cups)w.contactPair(writerBall,c,m=>{touching||=m.numSolverContacts()>0;});
  for(const f of fingers){
   w.contactPair(writerBall,f,m=>{if(m.numSolverContacts())firstFinger??=(n+1)/hz;});
   for(const c of [...cups,...rods,vanes[1]])w.contactPair(f,c,m=>{if(m.numSolverContacts())firstObstruction??=(n+1)/hz;});
  }
  if(Math.abs(writer.translation().z-centers[0])>.030&&!touching)release??=(n+1)/hz;
  for(const c of cups)w.contactPair(writerBall,c,m=>{if(m.numSolverContacts())lastWriterTouch=(n+1)/hz;});
  for(const r of rows){
   function contact(c){let found=false;w.contactPair(r.ball,c,m=>{found||=m.numSolverContacts()>0;});return found;}
   r.vane||=contact(vanes[r.i]);r.block||=contact(blockers[r.i]);
   for(let j=0;j<2;j++)if(contact(wells[r.i][j])){r.receipt??=2*j-1;if(r.receipt===2*j-1)r.seconds+=1/hz;}
  }
 }
 const clean=rows.map(({ball,...r})=>r), expected=shared?-near:near;
 const readPass=clean.every(r=>r.vane&&!r.block&&r.seconds>.25&&r.receipt===expected)
   &&nearCross===1&&farCross===(shared?1:0)
   &&expected*atRead.far>.60&&Math.abs(atRead.farVel)<.10
   &&firstNear<1.2&&-near*atRead.near>.60&&Math.abs(atRead.nearVel)<.10;
 const unloaded=firstFinger>firstNear&&release>firstFinger&&release<1.2&&lastWriterTouch<1.1&&firstObstruction===null;
 const pass=readPass&&(extractorActive?unloaded:release===null);
 w.free();return {hz,density,near,shared,extractorActive,writerMass,before,inertia,target,travelMin,travelMax,clean,nearCross,farCross,firstNear,lastWriterTouch,firstFinger,release,firstObstruction,unloaded,readPass,atRead,pass};
}
const rows=[];
for(const hz of [960,1920,3840])for(const d of [1000])for(const near of [-1,1])
 for(const ext of [true,false]){
  const shared=run(hz,d,near,true,ext);
  rows.push(shared,run(hz,d,near,false,ext),run(hz,d,near,false,ext,shared.inertia));
 }
console.log(JSON.stringify(rows,null,2));
