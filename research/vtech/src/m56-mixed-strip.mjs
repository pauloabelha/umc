/** Provisional follow-up: concurrent mixed marbles on the same measured-profile
 * strip; same potential law as finite-strip screen, no hidden route reset.
 * Boundary injections are external fixtures, never asserted to be B-block feeds.
 */
import R from '@dimforge/rapier3d-compat';
await R.init();
const pitch=.04, scale=3/154, radius=14*scale, slope=29/90, norm=Math.hypot(1,slope), span=90*scale*norm;
const e={x:1/norm,y:-slope/norm}, up={x:slope/norm,y:1/norm};
const pt=(s,n,z=0)=>({x:pitch*(e.x*s+up.x*n),y:pitch*(e.y*s+up.y*n),z:pitch*z});
const project=p=>({s:(p.x*e.x+p.y*e.y)/pitch,n:(p.x*up.x+p.y*up.y)/pitch,z:p.z/pitch});
const width=.38,thick=.12,dt=1/960,g=9.81,N=24;
const sources=Array.from({length:N},(_,i)=>pt(span*(i+.5)/N,thick/2));
function trial({order,strength,sigma,speed,gap}){
 const world=new R.World({x:0,y:-g,z:0});world.timestep=dt;
 const base=world.createRigidBody(R.RigidBodyDesc.fixed()), center=pt(span/2,thick/2);
 world.createCollider(R.ColliderDesc.cuboid(span*pitch/2,thick*pitch/2,width*pitch/2).setTranslation(center.x,center.y,center.z).setRotation({x:0,y:0,z:-Math.sin(Math.atan(slope)/2),w:Math.cos(Math.atan(slope)/2)}).setFriction(.09).setRestitution(.01),base);
 const balls=[];let invalid=false;
 for(let k=0;k<Math.ceil((2.5+gap*(order.length-1))/dt);k++){
  if(balls.length<order.length&&k>=Math.round(balls.length*gap/dt)){
   const i=balls.length,material=order[i],start=pt(.04,-radius-.012,i%2===0?-.08:.08),m=.002*(material==='metal'?2:1);
   if(balls.some(({body})=>{const p=body.translation();return Math.hypot(p.x-start.x,p.y-start.y,p.z-start.z)<radius*pitch*2;})){invalid=true;break;}
   const body=world.createRigidBody(R.RigidBodyDesc.dynamic().setTranslation(start.x,start.y,start.z).setLinvel(speed*e.x,speed*e.y,0).setCcdEnabled(true));
   world.createCollider(R.ColliderDesc.ball(radius*pitch).setMass(m).setFriction(.10).setRestitution(.01),body);balls.push({material,m,body,lost:false,drop:null,far:null});
  }
  for(const b of balls){const p=b.body.translation(),s=sigma*pitch,C=strength*b.m*g*s/N;
   const f={x:0,y:0,z:0};if(b.material==='metal')for(const q of sources){const dx=q.x-p.x,dy=q.y-p.y,dz=q.z-p.z,w=C*Math.exp(-(dx*dx+dy*dy+dz*dz)/(2*s*s))/(s*s);f.x+=w*dx;f.y+=w*dy;f.z+=w*dz;}
   b.body.resetForces(true);b.body.addForce(f,true);
  }
  world.step();
  for(const b of balls){const a=project(b.body.translation()),v=b.body.linvel();if(a.n< -radius-.45){b.lost=true;if(!b.drop)b.drop={t:(k+1)*dt,...a};}if(!b.far&&a.s>=span)b.far={t:(k+1)*dt,...a,vS:v.x*e.x+v.y*e.y,lostBefore:b.lost};}
 }
 const outcomes=balls.map(b=>({material:b.material,drop:b.drop,far:b.far,reached:!!b.far&&!b.far.lostBefore&&Math.abs(b.far.n+radius)<.15&&Math.abs(b.far.z)<width/2&&b.far.vS>0}));
 const passed=!invalid&&outcomes.length===order.length&&outcomes.every(b=>b.material==='metal'?b.reached:(!b.reached&&b.drop&&b.drop.s<span));
 world.free();return {order,strength,sigma,speed,gap,invalid,outcomes,passed};
}
// Six source-screen survivors (selection, not independent magnet calibration).
// New speed, lateral offset and arrival gaps; include both orders and repeats.
const rows=[];for(const [strength,sigma] of [[3,.6],[6,.3],[6,.6],[12,.3],[12,.6],[24,.3]])for(const speed of [.25,.75])for(const gap of [.15,.35,.75])for(const order of [['metal','ordinary','metal'],['ordinary','metal','ordinary'],['metal','metal','metal']])rows.push(trial({order,strength,sigma,speed,gap}));
console.log(JSON.stringify({status:'uncalibrated mixed strip-only boundary screen',rows},null,2));
