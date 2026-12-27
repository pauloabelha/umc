// Frozen previously reported eight cases. This observer changes only solver timestep.
// No force, shape, input, or state changes after simulation begins.
import fs from 'node:fs';
import {initPhysics,createLab,DT} from './physics.mjs';
import {PITCH,RADIUS} from './catalog.mjs';
await initPhysics();
const {center}=JSON.parse(fs.readFileSync('basin-protocol.json'));
const rows=fs.readFileSync('basin-antecedent.jsonl','utf8').trim().split('\n').map(JSON.parse);
const vec=o=>[o.x,o.y,o.z];
function run(row,dt){
 const {material,speed,offset,approachGap}=row.records[0];
 const lab=createLab('m56',{sourceHandoff:'b01',...center});
 lab.field=center.field;lab.sigma=center.sigma;lab.world.timestep=dt;
 if(!lab.drop(material,speed,offset))throw new Error('isolated inlet refused');
 const ball=lab.balls[0],pos=lab.strip.p(.04,-RADIUS-.012-approachGap,offset);
 ball.body.setTranslation({x:pos[0]*PITCH,y:pos[1]*PITCH,z:pos[2]*PITCH},true);
 let prev=vec(ball.body.translation()).map(v=>v/PITCH),visits=[],contacts={},samples=[];
 const snapshot=t=>({t,p:vec(ball.body.translation()).map(v=>v/PITCH),v:vec(ball.body.linvel()),w:vec(ball.body.angvel())});
 const sampleEvery=Math.round(.025/dt);
 for(let i=1;i<=Math.round(4/dt);i++){
   lab.step();const t=i*dt,s=snapshot(t),q=s.p;
   if(prev[0]>-1.45&&q[0]<=-1.45){const f=(prev[0]+1.45)/(prev[0]-q[0]),y=prev[1]+f*(q[1]-prev[1]),z=prev[2]+f*(q[2]-prev[2]);if(y>1.005&&y<1.36&&Math.abs(z+1.78)<.25)visits.push({port:'near',t,y,z})}
   lab.world.contactPairsWith(ball.collider,other=>{
      let impulse=0;
      lab.world.contactPair(ball.collider,other,m=>{for(let j=0;j<m.numContacts();j++)impulse+=Math.abs(m.contactImpulse(j));});
      if(impulse<=1e-9)return;
      const name=lab.colliderLabels.get(other.handle)||'unknown';
      const c=contacts[name]??={first:{...s,impulse},last:null,steps:0,sum:0,peak:0,lateSteps:0};
      c.last={...s,impulse};c.steps++;c.sum+=impulse;c.peak=Math.max(c.peak,impulse);if(t>=3)c.lateSteps++;
   });
   if(i%sampleEvery===0)samples.push(s);
   prev=q;
 }
 const final=snapshot(4);
 const tail=samples.filter(s=>s.t>=3);
 const displacement=Math.max(...tail.map(s=>Math.hypot(...s.p.map((x,j)=>x-final.p[j]))));
 const speedMax=Math.max(...tail.map(s=>Math.hypot(...s.v)));
 const result={seed:row.seed,index:row.i,baselinePass:row.pass,dt,material,speed,offset,approachGap,visits,pass:visits.length===1,final,tailMaxDisplacementCells:displacement,tailMaxSpeedMps:speedMax,contacts,samples};
 lab.free();return result;
}
for(const row of rows)for(const dt of [DT,DT/2,DT*2]){
 const result=run(row,dt);
 if(dt===DT && result.pass!==row.pass)throw new Error('Frozen baseline differs');
 console.log(JSON.stringify(result));
}
