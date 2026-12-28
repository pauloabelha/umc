import {initRapier} from '../mechanisms/rapier.mjs';
// The M03/T10 stack uses the existing stock-inspired component definitions.
// Two rail approaches are a proposed assembly; no claim of exact VTech fit.
import R from '@dimforge/rapier3d-compat';
import {installMerge} from './installer.mjs';
export const dt=1/960,radius=.010;
export async function createMerge(options={}){
 await initRapier();const p={railHeight:.075,railDistance:.048,railSlope:.025,spiralShift:-.015,funnelFriction:.2,...options};const world=new R.World({x:0,y:-9.81,z:0});world.timestep=dt;world.numSolverIterations=12;world.integrationParameters.lengthUnit=.1;const {shapes,geometry,entry:start}=installMerge(world,{id:"merge0",boundaryOnly:false,...p});
 let ball=null,tick=0,started=0,entry=null,exit=null,events=[],prev=null;
 const position=()=>{const q=ball?.translation();return q?[q.x,q.y,q.z]:null;};
 function drop(side,offset=0,feed=.14,mass=.002){if(ball)throw Error('Previous marble not completed');if(side!==-1&&side!==1)throw Error('Choose inlet');entry=side;started=tick;prev=null;exit=null;ball=world.createRigidBody(R.RigidBodyDesc.dynamic().setCcdEnabled(true).setCanSleep(false).setTranslation(...start(side,offset,feed)));world.createCollider(R.ColliderDesc.ball(radius).setMass(mass).setFriction(.18).setRestitution(0),ball);}
 function step(){world.step();tick++;if(!ball)return;const q=position();if(prev&&!exit&&(p.boundaryOnly?prev[1]>=-.012&&q[1]<-.012&&Math.hypot(q[0],q[2])<.023:prev[0]<=.06&&q[0]>.06&&q[2]>.038&&q[2]<.082&&q[1]>p.spiralShift-.14&&q[1]<p.spiralShift-.09)){exit={kind:'out',tick:tick-started,entry,position:q,velocity:Object.values(ball.linvel()),spin:Object.values(ball.angvel())};events.push(exit);world.removeRigidBody(ball);ball=null;}else if(q[1]<-.3||Math.abs(q[0])>.25||Math.abs(q[2])>.25){exit={kind:'escape',tick:tick-started,entry,position:q,velocity:Object.values(ball.linvel()),spin:Object.values(ball.angvel())};events.push(exit);world.removeRigidBody(ball);ball=null;}prev=q;}
 return {p,shapes,geometry,drop,step,get tick(){return tick},get position(){return position()},get ready(){return !ball},get events(){return events.slice()},dispose(){world.free()}};
}
