import {initRapier} from '../mechanisms/rapier.mjs';
// The M03/T10 stack uses the existing stock-inspired component definitions.
// Two rail approaches are a proposed assembly; no claim of exact VTech fit.
import R from '@dimforge/rapier3d-compat';
import {m03CollectorModel,t10SpiralModel} from '../../m03-t10-model.mjs';
import {channel} from '../../../../../src/components/channel.js';
export const dt=1/960,radius=.010;
export async function createMerge(options={}){
 await initRapier();const p={railHeight:.075,railDistance:.048,railSlope:.025,spiralShift:-.015,funnelFriction:.2,...options};const world=new R.World({x:0,y:-9.81,z:0});world.timestep=dt;world.numSolverIterations=12;world.integrationParameters.lengthUnit=.1;const fixed=world.createRigidBody(R.RigidBodyDesc.fixed());const shapes=[];
 function colliders(shape,position,rotation,color,owner,friction){if(shape.kind==='compound'){for(const ch of shape.children)colliders(ch.shape,ch.position.map((x,i)=>x+position[i]),ch.rotation,color,owner,friction);return;}let d;if(shape.kind==='box')d=R.ColliderDesc.cuboid(...shape.size.map(x=>x/2));else if(shape.kind==='trimesh')d=R.ColliderDesc.trimesh(Float32Array.from(shape.vertices),Uint32Array.from(shape.indices),R.TriMeshFlags.FIX_INTERNAL_EDGES);else throw Error(shape.kind);d.setTranslation(...position).setRotation({x:rotation[0],y:rotation[1],z:rotation[2],w:rotation[3]}).setFriction(friction).setRestitution(0);world.createCollider(d,fixed);shapes.push({shape,position,rotation,color,owner});}
 function component(def,id,offset=[0,0,0],friction){for(const b of def.physical(id).bodies)colliders(p.continuous?b.shape:b.collisionShape??b.shape,b.position.map((x,i)=>x+offset[i]),b.rotation,b.color,id,friction??b.friction??.2);}
 component(m03CollectorModel(),'M-03',[0,0,0],p.funnelFriction);if(!p.boundaryOnly)component(t10SpiralModel(),'T-10',[0,p.spiralShift,0]);
 for(const s of [-1,1])if(s!==p.omitRail)component(channel({name:'Ramp',points:[[s*.155,p.railHeight+p.railSlope,0],[s*p.railDistance,p.railHeight,0]],width:.035,wallHeight:.023,thickness:.004,color:'#2863bb'}),s<0?'left T-08':'right T-08');
 let ball=null,tick=0,started=0,entry=null,exit=null,events=[],prev=null;
 const position=()=>{const q=ball?.translation();return q?[q.x,q.y,q.z]:null;};
 function drop(side,offset=0,feed=.14,mass=.002){if(ball)throw Error('Previous marble not completed');if(side!==-1&&side!==1)throw Error('Choose inlet');entry=side;started=tick;prev=null;exit=null;ball=world.createRigidBody(R.RigidBodyDesc.dynamic().setCcdEnabled(true).setCanSleep(false).setTranslation(side*feed,p.railHeight+p.railSlope+.01,offset));world.createCollider(R.ColliderDesc.ball(radius).setMass(mass).setFriction(.18).setRestitution(0),ball);}
 function step(){world.step();tick++;if(!ball)return;const q=position();if(prev&&!exit&&(p.boundaryOnly?prev[1]>=-.012&&q[1]<-.012&&Math.hypot(q[0],q[2])<.023:prev[0]<=.06&&q[0]>.06&&q[2]>.038&&q[2]<.082&&q[1]>p.spiralShift-.14&&q[1]<p.spiralShift-.09)){exit={kind:'out',tick:tick-started,entry,position:q,velocity:Object.values(ball.linvel()),spin:Object.values(ball.angvel())};events.push(exit);world.removeRigidBody(ball);ball=null;}else if(q[1]<-.3||Math.abs(q[0])>.25||Math.abs(q[2])>.25){exit={kind:'escape',tick:tick-started,entry,position:q,velocity:Object.values(ball.linvel()),spin:Object.values(ball.angvel())};events.push(exit);world.removeRigidBody(ball);ball=null;}prev=q;}
 return {p,shapes,drop,step,get tick(){return tick},get position(){return position()},get ready(){return !ball},get events(){return events.slice()},dispose(){world.free()}};
}
