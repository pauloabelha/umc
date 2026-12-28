import {initRapier} from '../booklet/mechanisms/rapier.mjs';
import {dipoleForce} from './dipole-field.mjs';
import R from '@dimforge/rapier3d-compat';
import {colors,box,channel,PITCH,RADIUS,GRAVITY,validatePorts} from './catalog.mjs';
export async function initPhysics(){await initRapier();return R;}
const v=(p)=>({x:p[0]*PITCH,y:p[1]*PITCH,z:p[2]*PITCH});
function quat(yaw=0,roll=0){const a=yaw/2,b=roll/2;return{x:Math.sin(a)*Math.sin(b),y:Math.sin(a)*Math.cos(b),z:Math.cos(a)*Math.sin(b),w:Math.cos(a)*Math.cos(b)};}
export const DT=1/960;
// Accumulate the same field in a larger assembly. The marble position is
// in metres, the magnet samples and sigma in 40 mm cells.
export function addStripForce(f, p, strip, sigma, field, mass) {
  const sig = sigma * PITCH, C = field * mass * GRAVITY * sig / strip.spots.length;
  for (const q of strip.spots) {
    const dx = q[0] * PITCH - p.x, dy = q[1] * PITCH - p.y, dz = q[2] * PITCH - p.z;
    const weight = C * Math.exp(-(dx*dx + dy*dy + dz*dz) / (2*sig*sig)) / (sig*sig);
    f.x += weight * dx;
    f.y += weight * dy;
    f.z += weight * dz;
  }
}
export function createLab(kind,{restoringMass=3,maxTilt=1.72,outletDrop=0,brokenTrack=false,sourceHandoff=false,fieldLaw='gaussian',receiverClearance=.60,receiverWidth=.82,receiverWall=.32,receiverDrop=.35,ballFriction=.10}={}){
 const world=new R.World({x:0,y:-GRAVITY,z:0});world.timestep=DT; const fixed=world.createRigidBody(R.RigidBodyDesc.fixed());
 const shapes=[], moving=[], balls=[], events=[],connections=[],colliderLabels=new Map();let clock=0,paused=false, field=6,sigma=.30, body=null, pivot=null, strip=null;
 const add=(s,owner=fixed)=>{
   shapes.push({...s,body:owner===fixed?null:owner});if(s.physical===false)return;
   const q=s.rotation?quat(...s.rotation):quat(0,s.rot||0);let d=R.ColliderDesc.cuboid(...s.size.map(x=>x*PITCH/2)).setTranslation(s.p[0]*PITCH,s.p[1]*PITCH,s.p[2]*PITCH).setRotation(q).setFriction(s.friction??.11).setRestitution(.025);
   if(owner!==fixed)d=d.setMass(s.mass??.00004);const co=world.createCollider(d,owner); colliderLabels.set(co.handle,s.id);
 };
 const addAll=(ss,b)=>ss.forEach(s=>add(s,b));
 function support(x,y,z,id,col){ // decorative outer housing split into actual non-overlapping walls; no invented internal path
  shapes.push({kind:'support',id,p:[x,y,z],color:col,physical:false});
 }
 function base(x,z,cols,rows){for(let i=0;i<cols;i++)for(let j=0;j<rows;j++)shapes.push({kind:'base',id:`P-01/${i}/${j}`,p:[x+i,0,z+j],color:kind==='m56'?'baseDark':'base',physical:false});}
 function connect(id,a,b){connections.push({id,a,b});}
 if(kind==='track'){
  // Two stock-inspired ramps with a connected integer-cell boundary; inferred geometry.
  base(-3,-1,7,3);for(const [x,h] of [[-2,3],[0,2],[2,1]]) for(let y=0;y<h;y++)support(x,y+.5,0,'B-01',y%2?'orange':'blue');
  addAll(channel('T-08 / ramp A',[[-3,3,0],[-2,2.75,0],[0,2,0]],{color:'red',width:.85,wall:.34}));
  if(!brokenTrack)addAll(channel('T-08 / ramp B',[[0,2,0],[2,1.25,0],[3,1,0]],{color:'gray',width:.85,wall:.34}));
  addAll(channel('M-07 / catch',[[3,1,0],[3.7,.9,0],[4.5,.9,0]],{color:'yellow',width:1.15,wall:.45}));
  add(box('M-07 / end stop',[4.5,1.15,0],[.10,.55,1.15],'yellow'));
  connect('Ramp A → ramp B',[0,2,0],brokenTrack?[0,0,0]:[0,2,0]);connect('Ramp B → receiver',[3,1,0],[3,1,0]);
 }else if(kind==='m56'){
  // 5716 p3 normalized by post span. Rail start and end use the visible clear segment.
  const slope=29/90,norm=Math.hypot(1,slope),e=[1/norm,-slope/norm],up=[slope/norm,1/norm],span=90*3/154*norm;
  const origin=[-.88,3.05,0],p=(s,n,z=0)=>[origin[0]+e[0]*s+up[0]*n,origin[1]+e[1]*s+up[1]*n,z];
  const width=.38,thick=.12,center=p(span/2,thick/2),spots=Array.from({length:24},(_,i)=>p(span*(i+.5)/24,thick/2));
  add(box('M-56/contact strip',center,[span,thick,width],'yellow',-Math.atan(slope)));
  // The stock silhouette has raised longitudinal ribs and end clips; ribs are visual,
  // the modeled underside is the exact collision face. No unknown magnet hardware modeled.
  for(const z of [-.21,.21])add(box('M-56/mold rib',p(span/2,.18,z),[span,.14,.07],'yellow',-Math.atan(slope),false));
  // Source side profile constrains top heights; visual shells have provisional vertical scale and do not act as collision guides.
  const mounts=[{x:-1.5,top:3.40,count:3,col:sourceHandoff?'orange':'blue',id:sourceHandoff?'B-02':'B-01'},{x:1.5,top:2.78,count:3,col:'red',id:'B-05'}];
  for(const m of mounts){const h=m.top/m.count;for(let k=0;k<m.count;k++){let col=k===m.count-1?m.col:k%2?'orange':'blue';shapes.push({kind:'support',id:k===m.count-1?m.id:(k%2?'B-02':'B-01'),p:[m.x,(k+.5)*h,0],height:h,color:col,physical:false})}}
  // Yellow clip shells connect the visible ends to the projected side sockets.
  // Only the clear strip is a measured-profile collider; socket internals remain unobserved.
  const nearEnd=p(0,0),farEnd=p(span,0);
  add(box('M-56 near mounting clip',[-1.02,nearEnd[1]+.02,0],[.30,.34,.44],'yellow',0,false));
  add(box('M-56 far mounting clip',[1.02,farEnd[1]+.02,0],[.30,.34,.44],'yellow',0,false));
  if(sourceHandoff==='b01'){
   // Manual 5716 build 3-3: straight B01 receiver instead of B05/T04 turn.
   // Actual vertical opening not measured; clearance is a frozen sensitivity.
   const bed=farEnd[1]-receiverClearance;
   const straight=[[farEnd[0]-.02,bed,0],[1.5,bed,0],[3.35,bed-receiverDrop,0]];
   addAll(channel('B-01 / straight receiver candidate',straight,{color:'blue',width:receiverWidth,wall:receiverWall}));
   // No simulated T17 interface is claimed from this source assembly.
  }else if(sourceHandoff){
   // 5716 p21: B02 orange at F7, B05 red at I7, then lime T04 bend.
   // The side diagram p3 shows the receiver bed below the supporting
   // post top; estimated 0.45 cell difference. The obscured internal
   // B05 scoop is an expressly provisional passive channel, not CAD.
   const floor=farEnd[1]-2*RADIUS-.05,bed=mounts[1].top-.45;
   const x0=farEnd[0]-.08, y0=farEnd[1]-2*RADIUS-.05, x1=1.5, y1=bed;
   const smoothGuide=Array.from({length:13},(_,i)=>{const t=i/12,dx=x1-x0;
    const y=(2*t**3-3*t**2+1)*y0+(t**3-2*t**2+t)*dx*(-slope)+(-2*t**3+3*t**2)*y1;
    return [x0+t*dx,y,0];});
   const guide=sourceHandoff==='smooth' ? smoothGuide : (sourceHandoff==='clearance'||sourceHandoff==='mesh')
    ? [[farEnd[0]+.04,floor-.19,0],[1.12,floor-.22,0],[1.32,bed-.22,0],[1.5,bed,0]]
    : [[farEnd[0]-.15,floor,0],[farEnd[0]+.20,floor+.06,0],[1.35,bed-.14,0],[1.5,bed,0]];
   const bend=[[1.5,bed,0],[1.9,bed-.04,.09],[2.3,bed-.09,.35],[2.55,bed-.14,.75],[2.57,bed-.20,1.2]];
   if(sourceHandoff==='mesh'){
    // Same clearance centerline, continuous stitched contact surface. No altered endpoint or field.
    const width=.74,wall=.34,verts=[],idx=[];
    for(const p of guide){for(const q of [[0,-width/2],[0,width/2],[wall,-width/2],[wall,width/2]])verts.push(...[p[0]*PITCH,(p[1]+q[0])*PITCH,(p[2]+q[1])*PITCH]);}
    for(let i=0;i<guide.length-1;i++){const a=4*i,b=a+4;
      idx.push(a,a+1,b+1,a,b+1,b, a,b,b+2,a,b+2,a+2, a+1,a+3,b+3,a+1,b+3,b+1);}
    const d=R.ColliderDesc.trimesh(new Float32Array(verts),new Uint32Array(idx)).setFriction(.11).setRestitution(.025);
    const co=world.createCollider(d,fixed);colliderLabels.set(co.handle,'B05 clearance seamless contact mesh');
   }else addAll(channel('B-05 / hypothetical passive internal guide',guide,{color:'red',width:.74,wall:.34}));
   addAll(channel('T-04 / source-layout exit',bend,{color:'green',width:.82,wall:.32}));
   connect('B05 guide → T04',guide.at(-1),bend[0]);
  }else addAll(channel('T-06 upper receiver',[[1.5,2.78,0],[2.4,2.71,0],[3.35,2.47,0]],{color:'gray'}));
  // Candidate T17 lower catch: measured shape not available; model projected location.
  addAll(channel('T-17 curved catch',[[-.88,1.65,0],[-.57,1.57,-.05],[-.22,1.50,-.24],[.1,1.40,-.60],[.25,1.32,-1.05],[.11,1.22,-1.45],[-.24,1.16,-1.73],[-.7,1.07,-1.78],[-1.45,.98,-1.78]],{color:'gray',width:.82,wall:.23}));
  base(-2.5,-2.5,6,4);
  // Support heights are source estimates, not certified connections. The visible gap to each end is recorded.
  connect('Near strip to projected side socket',[-1.0,mounts[0].top-.35,0],p(0,0));connect('Far strip to projected side socket',[1.0,mounts[1].top-.30,0],p(span,0));
  // Entry isn't falsely connected; experiment uses a separate tangent boundary fixture.
  strip={p,e,up,origin,spots,span,width,radius:RADIUS};
 } else {
  // M18 p4: visibly widening scoop on yellow hinged base. Source does not show hinge internals.
  base(-2,-1.5,6,3);pivot=[0,2.50,0];body=world.createRigidBody(R.RigidBodyDesc.dynamic().setTranslation(...Object.values(v(pivot))).setAngularDamping(.4));
  const fixedAnchor=world.createRigidBody(R.RigidBodyDesc.fixed().setTranslation(...Object.values(v(pivot))));
  let joint=world.createImpulseJoint(R.JointData.revolute(v([0,0,0]),v([0,0,0]),{x:0,y:0,z:1}),fixedAnchor,body,true);joint.setLimits(-maxTilt,0);
  // Floor/side strips from same tapered profile, rolled-up front lip.
  const prof=[[-1.25,.32,.35],[-.72,.17,.43],[-.15,.02,.51],[.45,-.10,.58],[.86,-.11,.58],[1.10,.01,.50],[1.21,.16,.36]];
  for(let i=0;i<prof.length-1;i++){
   let[x,y,w]=prof[i],[X,Y,W]=prof[i+1],ang=Math.atan2(Y-y,X-x),L=Math.hypot(X-x,Y-y);add(box(`M-18/floor ${i}`,[(x+X)/2,(y+Y)/2-.035,0],[L+.016,.07,w+W],'green',ang),body);
   for(const sign of [-1,1])add(box(`M-18/rim ${i}/${sign}`,[(x+X)/2,(y+Y)/2+.16,sign*(w+W)/2],[L+.025,.34,.07],'green',ang),body);
  }
  add(box('M-18/front lip',[1.23,.25,0],[.07,.22,.72],'green'),body);
  // Effective restoring mass; unmeasured experimental assumption, not a new external actuator.
  world.createCollider(R.ColliderDesc.ball(.04*PITCH).setTranslation(-.7*PITCH,.2*PITCH,0).setSensor(true).setMass(restoringMass*.002),body);
  support(-1.65,.5,0,'B-01','blue');support(-1.65,1.5,0,'B-03','gray');support(-1.65,2.5,0,'B-01','blue');
  support(0,.5,0,'B-01','blue');support(0,1.5,0,'B-05','red');
  shapes.push({kind:'hinge',id:'M-18/yellow base',p:[0,2.20,0],color:'yellow',physical:false});
  addAll(channel('T-14 inlet',[[-2.75,3.95,0],[-2.45,3.55,0],[-1.95,3.15,0],[-1.35,2.90,0]],{color:'yellow'}));
  const outlet=[[.72,1.56,0],[1.15,1.35,0],[1.7,.95,0],[2.4,.60,0],[3.1,.48,0]].map(([x,y,z])=>[x,y-outletDrop,z]), receiver=[[3.10,.48,0],[3.8,.45,0]].map(([x,y,z])=>[x,y-outletDrop,z]);addAll(channel('T-08 outlet',outlet,{color:'red',width:.9,wall:.23}));
  addAll(channel('M-07 receiver',receiver,{color:'yellow',width:1.15,wall:.27}));connect('T08 → receiver',outlet.at(-1),receiver[0]);
 }
 add(box('test-bench floor',[0,-.15,0],[12,.12,9],'base',0,true));
 function drop(material='ordinary',speed=.35,offset=0,approachGap=0){
   if(!Number.isFinite(approachGap)||approachGap<0)throw new RangeError('approach gap must be finite and nonnegative');
   let pos,vel=[0,0,0];
   if(strip){pos=strip.p(.04,-RADIUS-.012-approachGap,offset);vel=[speed*strip.e[0],speed*strip.e[1],0]}
   else if(kind==='track'){pos=[-2.8,3.45,offset]}else {pos=[-2.62,4.27,offset]}
   return injectAtBoundary(material,pos,vel);
 }
 // Explicit laboratory boundary state, not a transport component.
 // Positions are in cells; velocity is m/s and spin rad/s.
 function injectAtBoundary(material,pos,vel,spin=[0,0,0]){
   if(![pos,vel,spin].every(a=>Array.isArray(a)&&a.length===3&&a.every(Number.isFinite)))
     throw new RangeError('boundary vectors must be finite triples');
   if(!['ordinary','metal'].includes(material))throw new RangeError('unknown marble material');
   if(balls.length>=24)return false;
   if(balls.some(b=>{const p=b.body.translation();return Math.hypot(p.x-pos[0]*PITCH,p.y-pos[1]*PITCH,p.z-pos[2]*PITCH)<2*RADIUS*PITCH}))return false;
   const b=world.createRigidBody(R.RigidBodyDesc.dynamic().setTranslation(...Object.values(v(pos))).setLinvel(...vel).setAngvel({x:spin[0],y:spin[1],z:spin[2]}).setCcdEnabled(true));let m=.002*(material==='metal'?2:1);const collider=world.createCollider(R.ColliderDesc.ball(RADIUS*PITCH).setMass(m).setFriction(ballFriction).setRestitution(.018),b);balls.push({body:b,collider,material,m,start:clock,seen:false,drop:false,far:false,nearCaught:false,out:false,escaped:false});events.push({t:clock,what:`${material} injected`});return true;
 }
 function step(){
  if(paused)return;for(const b of balls){const p=b.body.translation();if(strip){const f={x:0,y:0,z:0};if(b.material==='metal'&&field&&fieldLaw==='dipole'){const f1=dipoleForce([p.x/PITCH,p.y/PITCH,p.z/PITCH],strip,PITCH,sigma,field,b.m,GRAVITY);f.x=f1[0];f.y=f1[1];f.z=f1[2];}else if(b.material==='metal'&&field){addStripForce(f,p,strip,sigma,field,b.m);}b.body.resetForces(true);b.body.addForce(f,true);}}
  world.step();clock+=DT;
  for(const b of balls){const q=b.body.translation(),p=[q.x/PITCH,q.y/PITCH,q.z/PITCH];if(strip){const x=p[0]-strip.origin[0],y=p[1]-strip.origin[1],s=x*strip.e[0]+y*strip.e[1],n=x*strip.up[0]+y*strip.up[1];if(!b.drop&&n< -RADIUS-.45){b.drop=true;events.push({t:clock,what:`${b.material}: departed strip`});}if(!b.far&&s>=strip.span){b.far=true;let vel=b.body.linvel();b.seen=!b.drop&&Math.abs(n+RADIUS)<.15&&Math.abs(p[2])<strip.width/2&&vel.x*strip.e[0]+vel.y*strip.e[1]>0;events.push({t:clock,what:`${b.material}: ${b.seen?'far envelope':'far plane only'}`});}}
  else if(kind==='track'){if(!b.seen&&p[0]>0&&p[1]>1.95&&p[1]<2.6&&Math.abs(p[2])<.3){b.seen=true;events.push({t:clock,what:'Observed marble crossing ramp A exit plane'});}if(!b.out&&b.seen&&p[0]>3.25&&p[0]<4.45&&p[1]>.87+RADIUS-.05&&p[1]<1.65&&Math.abs(p[2])<.32&&Math.hypot(...Object.values(b.body.linvel()))<.04){b.settle=(b.settle??0)+DT;if(b.settle>=.30){b.out=true;events.push({t:clock,what:'PASS · marble captured and settled for 0.30 s in receiver'});}}else b.settle=0; if(!b.out&&!b.failure&&clock-(b.start??0)>4){b.failure=true;events.push({t:clock,what:'FAIL · receiver not reached and settled within 4 s'});}}
  else if(!b.out&&p[1]<1.0&&p[0]>1&&p[0]<4){b.out=true;events.push({t:clock,what:`${b.material}: below barrel, toward receiver`});}
    if(kind!=='track'&&!b.failure&&clock-b.start>4){b.failure=true;events.push({t:clock,what:'NOT QUALIFIED · no verified complete stock traversal and receiver capture'});}
    if(!b.escaped&&(p[1]<-.6||Math.abs(p[0])>6||Math.abs(p[2])>4.5)){b.escaped=true;events.push({t:clock,what:`${b.material}: escaped test fixture`});}
  }
 }
 return {kind,world,shapes,balls,events,connections,colliderLabels,ports:validatePorts(connections),pivot,body,strip,drop,injectAtBoundary,step,get time(){return clock},set field(x){field=x},get field(){return field},set sigma(x){sigma=x},set paused(v){paused=v},free(){world.free()}};
}
