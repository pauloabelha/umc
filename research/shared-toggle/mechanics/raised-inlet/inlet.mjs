import {createRequire} from 'node:module';
const require=createRequire(import.meta.url);
const {default:R}=await import(require.resolve('@dimforge/rapier3d-compat',{paths:[process.env.UMC_REPO??process.cwd()]}));
await R.init();
const vec=(x,y,z=0)=>({x,y,z});
function trial(bit,enabled,hz,speed,offset){
 const w=new R.World(vec(0,-9.81));w.timestep=1/hz;
 const fixed=w.createRigidBody(R.RigidBodyDesc.fixed());
 // Mirror the vane tilt at initialization. Never move it during a trial.
 const a=-bit*Math.PI/4;
 const vane=enabled?w.createCollider(R.ColliderDesc.cuboid(.022,.002,.025)
  .setTranslation(0,.08,0).setRotation({x:0,y:0,z:Math.sin(a/2),w:Math.cos(a/2)})
  .setFriction(.1).setRestitution(.05),fixed):null;
 const splitter=w.createCollider(R.ColliderDesc.cuboid(.002,.013,.025).setTranslation(0,.012,0).setRestitution(.05),fixed);
 const mouths=[];
 for(const sign of [-1,1]){
  // Static receiving wells centered at ±68 mm. Their outlet is not
  // connected to the loaded rocker in this isolated handoff model.
  mouths.push(w.createCollider(R.ColliderDesc.cuboid(.026,.002,.022)
   .setTranslation(sign*.068,-.014,0).setRestitution(.02).setFriction(.6),fixed));
  for(const d of [-1,1])w.createCollider(R.ColliderDesc.cuboid(.002,.012,.022)
   .setTranslation(sign*.068+d*.026,-.008,0).setRestitution(.02),fixed);
 }
 const marble=w.createRigidBody(R.RigidBodyDesc.dynamic().setTranslation(offset,.13,0).setLinvel(0,-speed,0).setCcdEnabled(true));
 const ball=w.createCollider(R.ColliderDesc.ball(.009).setRestitution(.05).setFriction(.1),marble);
 let contacted=false, hitSplitter=false, receipt=null,catchTime=0, side=0;
 for(let n=0;n<hz;n++){
  w.step();
  const contact=(other)=>{let yes=false;if(other)w.contactPair(ball,other,m=>{yes||=m.numSolverContacts()>0;});return yes;};
  contacted||=contact(vane); hitSplitter||=contact(splitter);
  const {x,y}=marble.translation();
  // Past the top of the physical divider plus the ball radius. Record
  // a full clearance crossing, not the first sign change of x.
  for(let i=0;i<2;i++)if(contact(mouths[i])){
   if(!side){side=i===0?-1:1;receipt={x,y,t:(n+1)/hz,exit:side};}
   if(side===(i===0?-1:1))catchTime+=1/hz;
  }
  if(y<-.05) break;
 }
 w.free();
 return {bit,enabled,hz,speed,offset,contacted,hitSplitter,receipt,catchTime,pass:contacted&&receipt?.exit===bit&&catchTime>.25&&!hitSplitter};
}
const rows=[];
for(const hz of [960,1920,3840])for(const enabled of [true,false])for(const bit of [-1,1])
 for(const speed of [.35,.55,.75])for(const offset of [-.002,0,.002])rows.push(trial(bit,enabled,hz,speed,offset));
console.log(JSON.stringify(rows,null,2));
