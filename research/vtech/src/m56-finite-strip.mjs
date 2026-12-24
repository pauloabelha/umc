/** A pre-handoff physics sensitivity screen, not a stock part proof.
 * Strip length and slope from 5716 page 3 manual schematic normalized
 * by the three-cell support span. The post interiors are NOT supplied.
 * Fields approximate the gradient of a smooth finite distributed potential.
 * No semantic dispatch, no material-specific velocity or pose resets.
 */
import R from '@dimforge/rapier3d-compat';
import fs from 'node:fs';
await R.init();
const source=JSON.parse(fs.readFileSync(new URL('../results/m56-digitized-profile.json',import.meta.url),'utf8'));
const scale=3/(source.points_px.far_post_center_x-source.points_px.near_post_center_x);
const len=(510-420)*scale, slope=29/90, radius=28*scale/2, pitch=.04;
const norm=Math.hypot(1,slope), cos=1/norm, sin=slope/norm;
// Local frame runs along the sloped strip; y increases outward/upwards.
const e={x:cos,y:-sin}, up={x:sin,y:cos};
const pt=(s,n,z=0)=>({x:pitch*(e.x*s+up.x*n),y:pitch*(e.y*s+up.y*n),z:pitch*z});
const project=p=>({s:(p.x*e.x+p.y*e.y)/pitch,n:(p.x*up.x+p.y*up.y)/pitch,z:p.z/pitch});
const span=len*norm, dt=1/960, mass=.002, g=9.81;
const fieldParameters=[0,3,6,12,24];const sigmas=[.15,.30,.60];const speeds=[.15,.35,.60,.90];const lateral=[0,.10];
// A single extruded overhead strip. width and thickness unmeasured.
const width=.38, thick=.12;const sampleCount=24;
const spots=Array.from({length:sampleCount},(_,i)=>pt(span*(i+.5)/sampleCount,thick*.5));
function trial({material,strength,sigma,speed,offset}){
 const world=new R.World({x:0,y:-g,z:0});world.timestep=dt;
 const base=world.createRigidBody(R.RigidBodyDesc.fixed());
 const center=pt(span/2,thick/2);
 const strip=world.createCollider(R.ColliderDesc.cuboid(span*pitch/2,thick*pitch/2,width*pitch/2).setTranslation(center.x,center.y,center.z).setRotation({x:0,y:0,z:-Math.sin(Math.atan(slope)/2),w:Math.cos(Math.atan(slope)/2)}).setFriction(.09).setRestitution(.01),base);
 // Boundary injection, already tangent just below the start. Actual near post is unknown.
 const start=pt(.04,-radius-.012,offset), m=mass*(material==='metal'?2:1);
 const ball=world.createRigidBody(R.RigidBodyDesc.dynamic().setTranslation(start.x,start.y,start.z).setLinvel(speed*e.x,speed*e.y,0).setCcdEnabled(true));
 world.createCollider(R.ColliderDesc.ball(radius*pitch).setMass(m).setFriction(.10).setRestitution(.01),ball);
 let lost=false,far=null,nearDrop=null,maxS=0,contacts=0,trace=[];
 for(let k=0;k<2400;k++){
  const p=ball.translation(),v=ball.linvel(),a=project(p);let f={x:0,y:0,z:0};
  // Gaussian-well potential U=-C sum exp(-d² /2σ²); analytic negative gradient.
  // Plastic has zero response; field is otherwise static and independent of route.
  if(material==='metal'&&strength>0){
   const sig=sigma*pitch, C=strength*m*g*sig/sampleCount;
   for(const q of spots){const dx=q.x-p.x,dy=q.y-p.y,dz=q.z-p.z, w=C*Math.exp(-(dx*dx+dy*dy+dz*dz)/(2*sig*sig))/(sig*sig);f.x+=w*dx;f.y+=w*dy;f.z+=w*dz;}
  }
  ball.resetForces(true);ball.addForce(f,true);world.step();
  // Observers never control motion. All intermediate failures preserved.
  const current=project(ball.translation()); const currV=ball.linvel();maxS=Math.max(maxS,current.s);
  if(current.n< -radius-.45){lost=true;if(!nearDrop)nearDrop={t:(k+1)*dt,...current};}
  if(!far&&current.s>=span){far={t:(k+1)*dt,...current,velocityAlong:currV.x*e.x+currV.y*e.y,velocityWorld:[currV.x,currV.y,currV.z],lostBefore:lost};}
  // Approximate near-contact directly from geometry, not a contact force receipt.
  if(current.s>=0&&current.s<=span&&Math.abs(current.n+radius)<.025&&Math.abs(current.z)<width/2)contacts++;
  if(k%120===0)trace.push({t:k*dt,...a});
  if(current.n < -4)break;
 }
 const reached=!!far&&!far.lostBefore&&Math.abs(far.n+radius)<.15&&Math.abs(far.z)<width/2&&far.velocityAlong>0;
 // This is only a rail boundary envelope; neither B-block nor T17 has been modeled.
 const result={material,strength,sigma,speed,offset,reached,far,nearDrop,lost,maxS,nearContactSamples:contacts,trace};world.free();return result;
}
const rows=[];for(const strength of fieldParameters)for(const sigma of sigmas)for(const speed of speeds)for(const offset of lateral)for(const material of ['metal','ordinary'])rows.push(trial({material,strength,sigma,speed,offset}));
console.log(JSON.stringify({status:'uncalibrated strip-only screen',span,scale,pitch,radius,slope,width,thick,dt,sampleCount,rows},null,2));
