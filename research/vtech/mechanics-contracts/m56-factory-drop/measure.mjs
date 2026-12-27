// Manufacturer 5716 printed p2 depicts ordinary marble falling below M56.
// Diagnostic only: freeze prior model inputs, delete the invented T17 catch,
// and observe planes below release. No new receiver or stock geometry.
import fs from 'node:fs';
import {initPhysics,createLab} from '../physics.mjs';
import {PITCH,RADIUS,GRAVITY} from '../catalog.mjs';
await initPhysics();
const {center}=JSON.parse(fs.readFileSync(new URL('../basin-protocol.json',import.meta.url)));
const vec=o=>[o.x,o.y,o.z];
const planes=[2.50,2.25,2.00,1.75]; // fixed hypothetical center heights, not stock elevations.
for (const hz of [480,960,1920])
for (const speed of [.25,.35,.45])
for (const offset of [-.08,0,.08])
for (const gap of [.05,.10,.20]) {
  const lab=createLab('m56',{sourceHandoff:'b01',...center});
  const removed=[];
  for(const [handle,label] of lab.colliderLabels) if(label.startsWith('T-17 curved catch/')){
    lab.world.removeCollider(lab.world.getCollider(handle),true); removed.push(label);
  }
  if(!removed.length) throw new Error('proxy not found');
  lab.world.timestep=1/hz;
  lab.field=center.field;lab.sigma=center.sigma;
  if(!lab.drop('ordinary',speed,offset)) throw new Error('refused');
  const b=lab.balls[0],position=lab.strip.p(.04,-RADIUS-.012-gap,offset);
  b.body.setTranslation({x:position[0]*PITCH,y:position[1]*PITCH,z:position[2]*PITCH},true);
  const start=vec(b.body.translation()).map(x=>x/PITCH),v0=vec(b.body.linvel());
  let prior=start, crossings=[], impulses=0, t=0;
  for(let i=1;i<=Math.ceil(.25*hz)&&crossings.length<planes.length;i++){
    lab.step();t=i/hz;const q=vec(b.body.translation()).map(x=>x/PITCH);
    lab.world.contactPairsWith(b.collider,other=>{
      lab.world.contactPair(b.collider,other,m=>{for(let j=0;j<m.numContacts();j++) impulses+=Math.abs(m.contactImpulse(j));});
    });
    for(const y of planes) {
      const h=start[1]-y;
      if(prior[1]>y&&q[1]<=y) {
        const a=(prior[1]-y)/(prior[1]-q[1]);
        const time=(i-1+a)/hz;
        const x=prior[0]+a*(q[0]-prior[0]),z=prior[2]+a*(q[2]-prior[2]);
        const idealT=(-(-v0[1])+Math.sqrt(v0[1]**2+2*GRAVITY*h*PITCH))/GRAVITY;
        const idealX=start[0]+v0[0]*idealT/PITCH;
        crossings.push({y,h,t:time,x,z,idealT,idealX,deltaX:x-idealX});
      }
    }
    prior=q;
  }
  if(crossings.length!==planes.length||impulses>1e-9) throw new Error('not free fall');
  console.log(JSON.stringify({hz,speed,offset,gap,start,v0,removed:removed.length,impulses,crossings}));
  lab.free();
}
