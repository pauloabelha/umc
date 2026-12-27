import R from '@dimforge/rapier3d-compat';
import {channel,PITCH,RADIUS,GRAVITY} from './catalog.mjs';
await R.init();
// Manual 571600 step 3-4 and French construction guide PDF p.5.
// A3 west edge to C1 north edge: delta 1.5 cells on both axes.
// Round arc and heights are explicit hypotheses; not measured stock geometry.
const radius=1.5, width=.82, wall=.32;
const mode=process.argv[2]??'port';
if(!['chord','port','isolate'].includes(mode))throw new Error('mode must be chord, port or isolate');
let exactIn=mode==='port',exactOut=exactIn;
function layout(segments,drop){
 const points=Array.from({length:segments+1},(_,i)=>{
  const t=i/segments, a=t*Math.PI/2;
  return [radius*Math.sin(a),2.33-drop*t,radius*(1-Math.cos(a))];
 });
 return {points,width,wall};
}
function quat(yaw=0,roll=0){const a=yaw/2,b=roll/2;return{x:Math.sin(a)*Math.sin(b),y:Math.sin(a)*Math.cos(b),z:Math.cos(a)*Math.sin(b),w:Math.cos(a)*Math.cos(b)}}
const sub=(a,b)=>a.map((x,i)=>x-b[i]);const unit=a=>{let l=Math.hypot(...a);return a.map(x=>x/l)};const dot=(a,b)=>a.reduce((s,x,i)=>s+x*b[i],0);
function add(s,world,fixed){const q=s.rotation?quat(...s.rotation):quat(0,s.rot||0);world.createCollider(R.ColliderDesc.cuboid(...s.size.map(x=>x*PITCH/2)).setTranslation(...s.p.map(x=>x*PITCH)).setRotation(q).setFriction(.11).setRestitution(.025),fixed)}
function run(segments,drop,hz,material,offset,speed,deleteMiddle){
 const id="T04 factory-plan arc candidate", DT=1/hz;
 const {points,width,wall}=layout(segments,drop),world=new R.World({x:0,y:-GRAVITY,z:0});world.timestep=DT;
 const fixed=world.createRigidBody(R.RigidBodyDesc.fixed());
 const geometry=channel(id,points,{width,wall});
 const brokenIndex=Math.floor((points.length-1)/2);
 for(const s of geometry)if(!deleteMiddle||!(s.id.includes('/floor'+brokenIndex)||s.id.includes('/wall'+brokenIndex+'/')))add(s,world,fixed);
 const a=points[0],u=exactIn?unit([1,-drop/(radius*Math.PI/2),0]):unit(sub(points[1],a)),horizontal=exactIn?[1,0,0]:unit([u[0],0,u[2]]),n=[-horizontal[2],0,horizontal[0]];
 const p=a.map((x,i)=>x+.055*u[i]+offset*n[i]);p[1]+=RADIUS+.008;
 const body=world.createRigidBody(R.RigidBodyDesc.dynamic().setTranslation(...p.map(x=>x*PITCH)).setLinvel(...u.map(x=>x*speed)).setCcdEnabled(true));
 world.createCollider(R.ColliderDesc.ball(RADIUS*PITCH).setMass(material==='metal'?.004:.002).setFriction(.10).setRestitution(.018),body);
 const end=points.at(-1),e=exactOut?[0,0,1]:unit([end[0]-points.at(-2)[0],0,end[2]-points.at(-2)[2]]),lat=[-e[2],0,e[0]],pos=()=>Object.values(body.translation()).map(x=>x/PITCH);
 let before=pos(),cross=null,terminal='timeout';
 for(let i=0;i<4/DT;i++){
  world.step();const after=pos(),a=dot(sub(before,end),e),b=dot(sub(after,end),e);
  if(a<0&&b>=0){
   const t=-a/(b-a),at=before.map((x,j)=>x+t*(after[j]-x));const vel=Object.values(body.linvel());
   const inAperture=Math.abs(dot(sub(at,end),lat))<=width/2-RADIUS+.02&&Math.abs(at[1]-end[1]-RADIUS)<.10&&dot(vel,e)>0;
   cross={step:i+1,at,vel,inAperture};terminal=inAperture?'pass':'wrong-port';break;
  }
  if(after[1]<end[1]-1){terminal='fell';break;}before=after;
 }
 const final=pos();world.free();return{id,segments,drop,hz,material,offset,speed,deleteMiddle,terminal,cross,final};
}
if(mode==='isolate'){
 // Matched descending-track failures selected from the independent port screen.
 for(const [segments,drop,hz,offset,speed] of [[4,.2,480,.06,.5],[4,.4,960,0,.5],[4,.4,1920,0,.5]])
  for(const material of ['ordinary','metal'])for(const a of [false,true])for(const b of [false,true]){
   exactIn=a;exactOut=b;
   console.log(JSON.stringify({...run(segments,drop,hz,material,offset,speed,false),exactIn,exactOut}));
  }
}else{
for(const segments of [4,8])for(const drop of [0,.2,.4])for(const hz of [480,960,1920])for(const material of ['ordinary','metal'])for(const speed of [.25,.35,.50])for(const offset of [-.06,0,.06])console.log(JSON.stringify(run(segments,drop,hz,material,offset,speed,false)));
for(const hz of [480,960,1920])for(const material of ['ordinary','metal'])for(const offset of [-.06,0,.06])console.log(JSON.stringify(run(4,.2,hz,material,offset,.35,true)));
}
