/** M-56 v2 paired Euclidean-projection diagnostic: manufacturer side profile p3 constrains down-slope and the lower/far catch heights. Approximate field/geometry sensitivity fixture.
 * No output is selected by material; the force law and colliders determine motion.
 * Manufacturer figure locates posts three cells apart, not magnetic field data. */
import R from '@dimforge/rapier3d-compat';
await R.init();
const pitch=.04, mass=.002, radius=.25;
const railLength=3, railSlope=.35;
const vec=(x,y,z)=>({x:x*pitch,y:y*pitch,z:z*pitch});
const yRail=x=>.6-railSlope*x;
function run({material,field,entrySpeed,lateral}){
 const world=new R.World({x:0,y:-9.81,z:0});world.timestep=1/960;
 const fixed=world.createRigidBody(R.RigidBodyDesc.fixed());
 const box=(x,y,z,hx,hy,hz,angle=0)=>world.createCollider(R.ColliderDesc.cuboid(hx*pitch,hy*pitch,hz*pitch).setTranslation(x*pitch,y*pitch,z*pitch).setRotation({x:0,y:0,z:Math.sin(angle/2),w:Math.cos(angle/2)}).setFriction(.11).setRestitution(.02),fixed);
 // Approximate the twin guide bars, lower catch and far discharge. No gate.
 for(const z of [-.17,.17])box(1.5,yRail(1.5),z,Math.hypot(railLength,railLength*railSlope)/2,.05,.07,-Math.atan(railSlope));
 box(-.65,-.05,0,.65,.05,.55,-Math.atan(.10)); box(.6,-1.45,0,.70,.05,.65); box(3.7,-.99,0,.70,.05,.65,-Math.atan(.10));
 const metallic=material==='metal';const m=mass*(metallic?2:1);
 const b=world.createRigidBody(R.RigidBodyDesc.dynamic().setTranslation(-.4*pitch,.245*pitch,lateral*pitch).setLinvel(entrySpeed,0,0).setCcdEnabled(true));
 world.createCollider(R.ColliderDesc.ball(radius*pitch).setMass(m).setRestitution(.01).setFriction(.12),b);
 let exit='none',event=null; const trajectory=[];
 for(let i=0;i<3840;i++){
  let p=b.translation(); const x=p.x/pitch,y=p.y/pitch,z=p.z/pitch;
  // Orthogonal projection onto finite rail centreline. Old horizontal clamp was not closest-point.
  const projection=(x+railSlope*(.6-y))/(1+railSlope*railSlope);
  const nearX=Math.max(0,Math.min(railLength,projection)), dy=yRail(nearX)-y, dx=nearX-x, dz=-z;
  // Smooth saturating attractive force towards nearest rail point. Field is
  // an uncertain coefficient; ordinary plastic susceptibility set to zero.
  // Force is not based on flow history and cannot teleport or set velocities.
  const d=Math.hypot(dx,dy,dz); const f=metallic?field*m*9.81/(1+(d/.38)**4):0;
  b.resetForces(true); if(d>1e-6)b.addForce({x:f*dx/d,y:f*dy/d,z:f*dz/d},true);
  world.step();
  if(i%120===0)trajectory.push({t:i/960,x,y,z});
  if(exit==='none'&&y<-1.05&&x>-.1&&x<1.4){exit='near-catch-region';event={t:i/960,x,y,z};}
  if(exit==='none'&&x>3.25&&y>-1.15){exit='far-region';event={t:i/960,x,y,z};}
  if(exit==='none'&&y<-2.0){exit='escape';event={t:i/960,x,y,z};}
 }
 const result={material,field,entrySpeed,lateral,exit,event,trajectory};world.free();return result;
}
const rows=[];
for(const field of [0,1,2,4,8,16])for(const material of ['ordinary','metal'])for(const entrySpeed of [.18,.35,.6,.9])for(const lateral of [0,.1])rows.push(run({material,field,entrySpeed,lateral}));
console.log(JSON.stringify({status:'uncalibrated-corrected-closest-point',engine:'Rapier 3D 0.20.0',pitch,radius,railLength,railSlope,rows},null,2));
