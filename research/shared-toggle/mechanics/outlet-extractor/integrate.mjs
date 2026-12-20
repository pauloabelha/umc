import {createRequire} from 'node:module';
const require=createRequire(import.meta.url);
const {default:R}=await import(require.resolve('@dimforge/rapier3d-compat',{paths:[process.env.UMC_REPO??process.cwd()]}));
await R.init();
const vec=(x,y,z=0)=>({x,y,z});
function trial(bit,enabled,hz,speed,offset){
 const w=new R.World(vec(0,-9.81));w.timestep=1/hz;w.lengthUnit=Number(process.env.ROCKER_LENGTH_UNIT??.1);
 const fixed=w.createRigidBody(R.RigidBodyDesc.fixed());
 const a=bit*Math.PI/4;
 const rocker=w.createRigidBody(R.RigidBodyDesc.dynamic().setTranslation(0,.08,0)
 .setRotation({x:0,y:0,z:Math.sin(a/2),w:Math.cos(a/2)}).setGravityScale(0).setAngularDamping(6));
 const joint=w.createImpulseJoint(R.JointData.revolute(vec(0,.08),vec(0,0),vec(0,0,1)),fixed,rocker,true);
 joint.setLimits(-.82,.82);
 const transfer=[];
 const xColumn=(.060+.054)*Math.SQRT1_2;
 for(const side of [-1,1])for(const jaw of [-1,1]){
  transfer.push(w.createCollider(R.ColliderDesc.cuboid(.003,.030,.018)
    .setTranslation(side*xColumn+jaw*.016,.142,0).setSensor(false)
    .setFriction(.35).setRestitution(0),fixed));
 }
 const fingers=[];
 for(const side of [-1,1])fingers.push(w.createCollider(R.ColliderDesc.ball(.002)
  .setTranslation(side*(.054-.100*Math.sin(.7645)),.08-.05-.100*Math.cos(.7645),-.0015)
  .setSensor(!enabled).setFriction(.06),fixed));
 const mouths=[],parts=[];
 for(const sign of [-1,1]){
  for(const z of [-.014,.014]){
   mouths.push(w.createCollider(R.ColliderDesc.cuboid(.018,.002,.007)
    .setTranslation(sign*.06,-.10,z).setRestitution(.02).setFriction(.6).setDensity(200),rocker));
   for(const d of [-1,1])parts.push(w.createCollider(R.ColliderDesc.cuboid(.002,.024,.007)
    .setTranslation(sign*.06+d*.018,-.078,z).setRestitution(.02).setFriction(.5).setDensity(200),rocker));
  }
 }
 let xAtRaisedFloor=null;
 const yRaisedFloor=.08+(.06-.10)*Math.SQRT1_2;
 const xRaisedCenter=bit*(.06+.10)*Math.SQRT1_2;
 parts.push(...mouths);
 if(process.env.EMPTY==='1'){
  const toward=-bit;
  rocker.setAngularDamping(0);
  rocker.setRotation({x:0,y:0,z:Math.sin(bit*.815/2),w:Math.cos(bit*.815/2)},true);
  rocker.addTorque(vec(0,0,toward*.001),true);
  let min=Infinity,max=-Infinity,contact=false,firstContact=null;
  for(let n=0;n<5*hz;n++){w.step();const q=rocker.rotation(),t=2*Math.atan2(q.z,q.w);min=Math.min(min,t);max=Math.max(max,t);
   for(const p of parts)for(const c of [...transfer,...fingers])w.contactPair(p,c,m=>{if(m.numSolverContacts()){contact=true;firstContact??={time:(n+1)/hz,t,pivot:rocker.translation(),dist:m.solverContactDist(0)};}});
  }
  w.free();return {bit,hz,min,max,contact,firstContact,pass:min<-.809&&max>.809&&!contact};
 }
 const marble=w.createRigidBody(R.RigidBodyDesc.dynamic().setTranslation(bit*xColumn+offset,.163,0).setLinvel(bit*speed,-.1,0).setCcdEnabled(true));
 const ball=w.createCollider(R.ColliderDesc.ball(.009).setDensity(Number(process.env.BALL_DENSITY??1)).setRestitution(.05).setFriction(.1),marble);
 let retained=0, lastContact=null, lastContactAfterFlip=null, exitY=null, contactLate=0, crossings=0, prev=bit, elapsed=0; let contacted=false, hitSplitter=false, receipt=null,catchTime=0, side=0, firstCross=null,minSignedAngle=Math.abs(a);
 let firstFinger=null, firstArmObstruction=null, release=null;
 const angle=()=>{const q=rocker.rotation();return 2*Math.atan2(q.z,q.w);};
 for(let n=0;n<2*hz;n++){
  const t=angle();rocker.resetTorques(true);
  rocker.addTorque(vec(0,0,-.004*t*(t*t-a*a)),true);
  w.step();
  minSignedAngle=Math.min(minSignedAngle,bit*angle());
  if(bit*angle()<=0&&firstCross===null)firstCross=(n+1)/hz;
  const contact=(other)=>{let yes=false;if(other)w.contactPair(ball,other,m=>{yes||=m.numSolverContacts()>0;});return yes;};
  contacted||=transfer.some(contact);
  const {x,y}=marble.translation();
  if(y<yRaisedFloor&&xAtRaisedFloor===null)xAtRaisedFloor=x;
  // Past the top of the physical divider plus the ball radius. Record
  // a full clearance crossing, not the first sign change of x.
  for(let i=0;i<4;i++)if(contact(mouths[i])){
   if(!side){side=i<2?-1:1;receipt={x,y,t:(n+1)/hz,exit:side};}
   if(side===(i<2?-1:1))catchTime+=1/hz;
  }
  const rel = rocker.translation(), ct=Math.cos(angle()), st=Math.sin(angle());
  const lx=ct*(x-rel.x)+st*(y-rel.y), ly=-st*(x-rel.x)+ct*(y-rel.y);
  if(n>=.75*hz && Math.abs(lx-bit*.06)<.009 && ly>-.102 && ly<-.050) retained++;
  const now=(n+1)/hz; elapsed=now;
  const sign=Math.sign(angle())||prev;
  if (sign!==prev) crossings++;
  prev=sign;
  if (parts.some(contact)) {lastContact=now; if(firstCross) lastContactAfterFlip=now; if(now>=.75) contactLate++;}
  if(y<-.15&&exitY===null)exitY=now;
  if(fingers.some(contact))firstFinger??=now;
  if(Math.abs(marble.translation().z)>.030&&!parts.some(contact))release??=now;
  for(const c of [...transfer,...fingers])for(const p of parts)
    w.contactPair(p,c,m=>{if(m.numSolverContacts())firstArmObstruction??=now;});
 }
 const final=angle(),finalOmega=rocker.angvel().z,finalY=marble.translation().y,finalZ=marble.translation().z;
 w.free();
 return {bit,enabled,hz,speed,offset,contacted,hitSplitter,receipt,catchTime,retained,lastContact,lastContactAfterFlip,exitY,contactLate,crossings,elapsed,finalAngle:final,finalOmega,finalY,finalZ,xAtRaisedFloor,xRaisedCenter,yRaisedFloor,firstCross,minSignedAngle,firstFinger,firstArmObstruction,release,pass:receipt?.exit===bit&&receipt.t<firstCross&&crossings===1&&firstFinger>firstCross&&release>firstFinger&&firstArmObstruction===null&&lastContact<1.8&&bit*final<-.6&&Math.abs(finalOmega)<.1};
}
const rows=[];
for(const hz of [960,1920,3840])for(const enabled of (process.env.EMPTY==='1'?[true]:[true,false]))for(const bit of [-1,1])
 for(const speed of (process.env.EMPTY==='1'?[.55]:[.35,.55,.75]))for(const offset of (process.env.EMPTY==='1'?[0]:[-.002,0,.002]))rows.push(trial(bit,enabled,hz,speed,offset));
console.log(JSON.stringify(rows,null,2));
