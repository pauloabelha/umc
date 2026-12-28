import {circuits} from '../../../papers/umc-course/primitives/two-bit.mjs';
// Two M-08-style rockers in one rigid-body world; no semantic steering.
// Connector/funnel shapes are uncalibrated, source-inspired model hypotheses.
import R from '@dimforge/rapier3d-compat';
import {receiverPoints,receiverSurface,modelGeometry,installRocker,rockerBox} from './dynamics.mjs';
import {initRapier} from '../mechanisms/rapier.mjs';
const scale=.06,dt=1/960,g=modelGeometry;

export const transform=(p,o)=>p.map((v,i)=>v+o[i]);
const meters=p=>({x:p[0]*scale,y:p[1]*scale,z:p[2]*scale});
export function funnelSurface({rim=.90,hole=.25,top=3.92,bottom=3.55,neck=0}={}){
 const vertices=[],indices=[],n=48,profile=neck>0?[[hole,bottom-neck],[hole,bottom],[rim,top]]:[[hole,bottom],[rim,top]],stride=profile.length;for(let i=0;i<n;i++){const a=i*2*Math.PI/n,c=Math.cos(a),s=Math.sin(a);for(const [r,y] of profile)vertices.push(r*c,y,r*s);}
 for(let i=0;i<n;i++)for(let j=0;j<stride-1;j++){const a=stride*i+j,b=stride*((i+1)%n)+j;indices.push(a,b,a+1,a+1,b,b+1);}return {vertices,indices};
}
export const candidate=Object.freeze({rise:2.15,forward:2.6,rim:1,hole:.22,top:4.28,bottom:3.65,neck:.1});
// Only the carry/borrow branch enters the high bit. Use the printed
// two-bit net to place its receiver, including in the semantic projection.
export function placement(operation,p=candidate){
 if(!['inc','dec','counter'].includes(operation))throw Error('Unknown two-bit board');
 const carry=circuits[operation].wire.slice(0,2).indexOf(2);
 if(carry<0)throw Error('Missing high-bit inlet');
 return {carry,offsets:[[0,p.rise,0],[carry?1.5:-1.5,0,p.forward]]};
}
export async function rippleDynamics(initial=0,operation='inc',options={}){
 await initRapier();const p={...candidate,...options};const {carry,offsets}=placement(operation,p);
 const world=new R.World({x:0,y:-9.81,z:0});world.timestep=dt;world.numSolverIterations=12;world.integrationParameters.lengthUnit=.1;
 const fixed=world.createRigidBody(R.RigidBodyDesc.fixed()),rockers=[],meshes=[];
 function mesh(m,o,kind,site,side){if(p.cut===(kind==='funnel'?'B.bowl':(site?'B':'A')+(side<0?'.left':'.right')))return;const coords=[];for(let i=0;i<m.vertices.length;i+=3)coords.push(...transform(m.vertices.slice(i,i+3),o));world.createCollider(R.ColliderDesc.trimesh(new Float32Array(coords.map(x=>x*scale)),new Uint32Array(m.indices),R.TriMeshFlags.FIX_INTERNAL_EDGES).setFriction(.23).setRestitution(0),fixed);meshes.push({...m,vertices:coords,kind,site,side});}
 for(let i=0;i<2;i++){
  const o=offsets[i],pivot=transform(g.pivot,o),pose=(initial>>i)&1;
  rockers.push(installRocker(world,pivot,pose,g));
  for(const sign of [-1,1]){rockerBox(world,fixed,transform([0,3.13,sign*.34],o),[1.12,.43,.035]);mesh(receiverSurface(receiverPoints(sign)),o,'receiver',i,sign);}
  if(i===1)mesh(funnelSurface(p),o,'funnel',i,0);
 }
 const angle=i=>{const q=rockers[i].rotation();return 2*Math.atan2(q.z,q.w)};
 const word=()=>Number(angle(0)<0)+2*Number(angle(1)<0);
 let ball=null,tick=0,count=0,prev=null,entryTick=0,exit=null,oldWord=initial;const events=[],crossings=[];
 const position=()=>{if(!ball)return null;const q=ball.translation();return[q.x/scale,q.y/scale,q.z/scale]};
 function drop({x=0,z=0}={}){if(ball)throw Error('Wait for readiness');oldWord=word();entryTick=tick;exit=null;prev=null;crossings.length=0;const v=meters(transform([x,g.entry[1],z],offsets[0]));ball=world.createRigidBody(R.RigidBodyDesc.dynamic().setCanSleep(false).setCcdEnabled(true).setTranslation(v.x,v.y,v.z));world.createCollider(R.ColliderDesc.ball(g.radius*scale).setMass(.005).setFriction(.15).setRestitution(0),ball);count++}
 function step(){world.step();tick++;if(!ball)return;const q=position();if(prev&&!exit){for(let i=0;i<2;i++)for(const s of [-1,1]){const [x,y,z]=transform([s*1.5,1.99,2.02],offsets[i]);if(prev[2]<=z&&q[2]>z&&Math.abs(q[0]-x)<.4&&Math.abs(q[1]-y)<.65){const e={site:i,out:s>0?1:0,tick:tick-entryTick,position:q};crossings.push(e);if(i===1||e.out!==carry)exit=e;}}}
  if(exit&&tick-entryTick>exit.tick+96&&rockers.every((r,i)=>Math.abs(r.angvel().z)<.15&&Math.abs(Math.abs(angle(i))-g.angle)<.03)){events.push({marble:count,oldWord,word:word(),exit,crossings:crossings.slice()});world.removeRigidBody(ball);ball=null;}prev=q;
 }
 return {p,offsets,meshes,drop,step,get word(){return word()},get angles(){return rockers.map((_,i)=>angle(i))},get ball(){return position()},get ready(){return !ball},get events(){return events.slice()},get ticks(){return tick},get crossings(){return crossings.slice()},dispose(){world.free()}};
}
