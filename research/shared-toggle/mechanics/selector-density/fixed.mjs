import {createRequire} from 'node:module';
const require=createRequire(import.meta.url);
const {default:R}=await import(require.resolve('@dimforge/rapier3d-compat',{paths:[process.env.UMC_REPO??process.cwd()]}));
await R.init();
const density=Number(process.env.MARBLE_DENSITY??1);
const vec=(x,y,z=0)=>({x,y,z});
function trial(bit,enabled,hz,speed,offset){
 const w=new R.World(vec(0,-9.81));w.timestep=1/hz;
 const fixed=w.createRigidBody(R.RigidBodyDesc.fixed());
 // Mirror the vane tilt at initialization. Never move it during a trial.
 const a=bit*Math.PI/4;
 const vane=enabled?w.createCollider(R.ColliderDesc.cuboid(.022,.002,.025)
  .setTranslation(0,.08,0).setRotation({x:0,y:0,z:Math.sin(a/2),w:Math.cos(a/2)})
  .setFriction(.1).setRestitution(.05),fixed):null;
 const splitter=w.createCollider(R.ColliderDesc.cuboid(.002,.013,.025).setTranslation(0,.012,0).setRestitution(.05),fixed);
 const marble=w.createRigidBody(R.RigidBodyDesc.dynamic().setTranslation(offset,.13,0).setLinvel(0,-speed,0).setCcdEnabled(true));
 const ball=w.createCollider(R.ColliderDesc.ball(.009).setDensity(density).setRestitution(.05).setFriction(.1),marble);
 let contacted=false, hitSplitter=false, receipt=null;
 for(let n=0;n<hz;n++){
  w.step();
  const contact=(other)=>{let yes=false;if(other)w.contactPair(ball,other,m=>{yes||=m.numSolverContacts()>0;});return yes;};
  contacted||=contact(vane); hitSplitter||=contact(splitter);
  const {x,y}=marble.translation();
  // Past the top of the physical divider plus the ball radius. Record
  // a full clearance crossing, not the first sign change of x.
  if(y<.015 && Math.abs(x)>.014){receipt={x,y,t:(n+1)/hz,exit:Math.sign(x)};break;}
  if(y<-.05) break;
 }
 const mass=marble.mass();
 w.free();
 return {bit,enabled,hz,speed,offset,density,mass,contacted,hitSplitter,receipt,pass:contacted&&receipt?.exit===-bit&&!hitSplitter};
}
const rows=[];
for(const hz of [960,1920])for(const enabled of [true,false])for(const bit of [-1,1])
 for(const speed of [.35,.55,.75])for(const offset of [-.002,0,.002])rows.push(trial(bit,enabled,hz,speed,offset));
console.log(JSON.stringify(rows,null,2));
