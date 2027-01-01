// Exploratory M-08 mechanical model, NOT extracted stock geometry.
// Nominal cell scale and unmeasured passive T rocker. The solver, not the
// semantic transition, determines the outlet and retained angle.
import R from '@dimforge/rapier3d-compat';
import {initRapier} from '../mechanisms/rapier.mjs';

const scale=.06, dt=1/960;
// The exterior chute and rail share one continuous nominal centerline.
export const chutePoints=s=>[[s*.68,2.66,0],[s*.99,2.59,0],[s*1.20,2.51,.05],[s*1.37,2.43,.19],[s*1.47,2.32,.40],[s*1.50,2.24,.65]];
export const railPoints=s=>[[s*1.50,2.24,.65],[s*1.50,2.12,1.35],[s*1.50,1.99,2.02]];
export const receiverPoints=s=>[...chutePoints(s),...railPoints(s).slice(1)];
export function receiverSurface(points,halfWidth=.33,wallHeight=.48){
  const vertices=[],indices=[],count=points.length;
  for(let i=0;i<count;i++){
    const p=points[i],a=points[Math.max(0,i-1)],b=points[Math.min(count-1,i+1)];
    const dx=b[0]-a[0],dz=b[2]-a[2],l=Math.hypot(dx,dz),sx=-dz/l,sz=dx/l;
    for(const [side,height] of [[-1,wallHeight],[-1,0],[1,0],[1,wallHeight]])vertices.push(p[0]+side*sx*halfWidth,p[1]+height,p[2]+side*sz*halfWidth);
  }
  for(let i=0;i<count-1;i++)for(let j=0;j<3;j++){const a=4*i+j,b=a+4;indices.push(a+1,b,a,b+1,b,a+1);}
  return {vertices,indices};
}
const vec=(x,y,z)=>({x:x*scale,y:y*scale,z:z*scale});
const rotation=a=>({x:0,y:0,z:Math.sin(a/2),w:Math.cos(a/2)});
export const modelGeometry=Object.freeze({pivot:[0,3.05,0],radius:.18,finHeight:.42,armWidth:1.50,halfDepth:.30,angle:.4,entry:[0,4.25,0]});
export function rockerBoxes(g=modelGeometry){
  return [
    {center:[0,0,0],half:[g.armWidth/2,.033,g.halfDepth],mass:.0002},
    {center:[0,g.finHeight/2,0],half:[.033,g.finHeight/2,g.halfDepth],mass:.0008},
  ];
}
export function installRocker(world,pivot,initial,g=modelGeometry){
  const [px,py,pz]=pivot,anchor=world.createRigidBody(R.RigidBodyDesc.fixed().setTranslation(px*scale,py*scale,pz*scale));
  const rocker=world.createRigidBody(R.RigidBodyDesc.dynamic().setCanSleep(false).setCcdEnabled(true).setAngularDamping(.1).setTranslation(px*scale,py*scale,pz*scale).setRotation(rotation(initial?-g.angle:g.angle)));
  for(const {center,half,mass} of rockerBoxes(g))rockerBox(world,rocker,center,half,mass);
  world.createImpulseJoint(R.JointData.revolute(vec(0,0,0),vec(0,0,0),{x:0,y:0,z:1}),anchor,rocker,true).setLimits(-g.angle,g.angle);
  return rocker;
}
export function rockerBox(world,body,center,half,mass,angle=0){let d=R.ColliderDesc.cuboid(...half.map(x=>x*scale)).setTranslation(...center.map(x=>x*scale)).setRotation(rotation(angle)).setFriction(.2).setRestitution(0);if(mass)d.setMass(mass);return world.createCollider(d,body);}
export async function m08Dynamics(initial=0,options={}){
  await  initRapier();
  const g={...modelGeometry,...options};const world=new R.World({x:0,y:-9.81,z:0});world.timestep=dt;world.numSolverIterations=12;world.integrationParameters.lengthUnit=.1;
  const rocker=installRocker(world,g.pivot,initial,g);
  const fixed=world.createRigidBody(R.RigidBodyDesc.fixed());
  // Inlet and outlet surfaces form a visible, centered section. A finite gap
  // at each end of the lever prevents a collision with its fixed receiver.
  for(const sign of [-1,1])rockerBox(world,fixed,[0,3.13,sign*.34],[1.12,.43,.035],null);
  function receiver(points){
    const mesh=receiverSurface(points);
    const collider=R.ColliderDesc.trimesh(new Float32Array(mesh.vertices.map(x=>x*scale)),new Uint32Array(mesh.indices),R.TriMeshFlags.FIX_INTERNAL_EDGES).setFriction(.23).setRestitution(0);
    world.createCollider(collider,fixed);
  }
  for(const side of [-1,1])if(options.cut!==(side<0?'A.left':'A.right'))receiver(receiverPoints(side));
  let ball=null,ticks=0,count=0,events=[],exit=null,ready=true,dropTick=0,oldPose=initial;
  const angle=()=>{const q=rocker.rotation();return 2*Math.atan2(q.z,q.w);};
  const pose=()=>angle()<0?1:0;
  const location=b=>{const p=b.translation();return [p.x/scale,p.y/scale,p.z/scale];};
  const measurement=b=>{const p=b.translation(),v=b.linvel(),w=b.angvel();return {position:[p.x,p.y,p.z],velocity:[v.x,v.y,v.z],spin:[w.x,w.y,w.z]};};
  let admission=null;
  const mechanism=()=>({angle:angle(),spin:rocker.angvel().z});
  function drop({x=0,z=0,velocity=[0,0,0],spin=[0,0,0]}={}){
    if(!ready||ball)throw Error('Wait until the previous marble has left and the rocker settled');
    oldPose=pose();dropTick=ticks;exit=null;ready=false;
    ball=world.createRigidBody(R.RigidBodyDesc.dynamic().setCanSleep(false).setCcdEnabled(true).setTranslation((g.entry[0]+x)*scale,g.entry[1]*scale,(g.entry[2]+z)*scale));
    world.createCollider(R.ColliderDesc.ball(g.radius*scale).setMass(.005).setFriction(.15).setRestitution(0),ball);
    ball.setLinvel({x:velocity[0],y:velocity[1],z:velocity[2]},true);
    ball.setAngvel({x:spin[0],y:spin[1],z:spin[2]},true);
    count++;admission={marble:measurement(ball),mechanism:mechanism(),tick:ticks};
  }
  function step(){world.step();ticks++;if(ball&&!exit){const p=location(ball);if(p[2]>2.03&&p[1]<2.60&&Math.abs(Math.abs(p[0])-1.50)<.40){exit={marble:count,out:p[0]>0?1:0,position:p,tick:ticks-dropTick,measurement:measurement(ball),mechanism:mechanism()};}}
    // Observe a completed exit, then wait for settling. Only remove the ball
    // after it is beyond the modeled outlet; never alter the rocker.
    if(ball&&exit&&ticks-dropTick>exit.tick+96&&Math.abs(rocker.angvel().z)<.15&&Math.abs(Math.abs(angle())-g.angle)<.03){const p=location(ball);events.push({...exit,oldPose,pose:pose(),angle:angle(),readyTick:ticks-dropTick,finalPosition:p,admission,readyMechanism:mechanism()});world.removeRigidBody(ball);ball=null;ready=true;}
  }
  return {drop,step,get pose(){return pose()},get angle(){return angle()},get ready(){return ready},get events(){return events.slice()},get ball(){return ball?location(ball):null},get ticks(){return ticks},get admission(){return admission},get currentMeasurement(){return ball?measurement(ball):null},get mechanism(){return mechanism()},get exit(){return exit},g,dispose(){world.free();}};
}
