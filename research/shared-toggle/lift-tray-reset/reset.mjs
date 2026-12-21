import fs from 'node:fs';
import R from '@dimforge/rapier3d-compat';
await R.init();
const root=process.argv[2], delay=5.60, period=5.5;
const {mouth}=JSON.parse(fs.readFileSync(
  root+'/research/shared-toggle/blind-return-dock/receipts.json','utf8')).entries.find(e=>e.installed);
const ease=v=>{const x=Math.min(1,Math.max(0,v));return x*x*(3-2*x);};
function trial(hz,lanes,cut){
 const w=new R.World({x:0,y:-9.81,z:0}); w.timestep=1/hz;
 try {
  const car=w.createRigidBody(R.RigidBodyDesc.kinematicPositionBased()), docks=[], moving=[];
  const cub=(a,b,c,x,y,z)=>R.ColliderDesc.cuboid(a,b,c).setTranslation(x,y,z).setFriction(.65);
  for(const j of [-1,0,1]){
   const x=j*.06;
   for(const b of [[.023,.003,.070,x,-.016,.034],[.023,.027,.002,x,.011,.104],
                    [.002,.029,.070,x-.021,.010,.034],[.002,.029,.070,x+.021,.010,.034]])
    moving.push(w.createCollider(cub(...b),car));
   const floor=cub(.023,.003,.0754,x,.1305,-.135).setRotation({x:-Math.sin(.05),y:0,z:0,w:Math.cos(.05)});
   docks.push(w.createCollider(floor.setSensor(cut)));
   for(const s of [-1,1])docks.push(w.createCollider(cub(.002,.024,.075,x+s*.021,.153,-.135)));
  }
  const records=[], spawn=[1,1+Math.round(delay*hz)];
  let overlap=null;
  for(let tick=1;tick<=Math.round(2*period*hz);tick++){
   const t=tick/hz, phase=t%period;
   for(const [i,at] of spawn.entries())if(tick===at && i<lanes.length){
    const lane=lanes[i],x=.06*lane;
    const ball=w.createRigidBody(R.RigidBodyDesc.dynamic().setCcdEnabled(true).setTranslation(x,0,0));
    const collider=w.createCollider(R.ColliderDesc.ball(.011).setMass(.005).setFriction(.65),ball);
    const [vx,vy,vz]=mouth.velocity;ball.setLinvel({x:vx,y:vy,z:vz},true);
    records.push({ball,collider,x,row:{lane,escape:null,release:null,floor:null,out:null}});
   }
   const h=.205*(ease((phase-.4)/2)-ease((phase-3.6)/1.5));
   const a=-.610865*(ease((phase-2.4)/.4)-ease((phase-3.2)/.4));
   car.setNextKinematicTranslation({x:0,y:h,z:0});
   car.setNextKinematicRotation({x:Math.sin(a/2),y:0,z:0,w:Math.cos(a/2)});
   w.step();
   if(!overlap)for(const m of moving)for(const d of docks){
    if(m.shape.intersectsShape(m.translation(),m.rotation(),d.shape,d.translation(),d.rotation()))
     overlap={tick,m:moving.indexOf(m),d:docks.indexOf(d)};
   }
   for(const {ball,collider,row,x} of records){
    const p=ball.translation(),v=ball.linvel(), dx=p.x-x;
    const sample=()=>({tick,dx,y:p.y,z:p.z,vz:v.z});
    if(!row.release && phase<2.4 && (p.z<-.035||p.z>.116||Math.abs(dx)>.025))row.escape??=sample();
    if(phase>2.4 && p.z<-.035 && v.z<0)row.release??=sample();
    if(row.release&&!row.floor)w.contactPair(collider,docks[(row.lane+1)*3],(m)=>{
      if(m.numContacts()>0)row.floor=sample();
    });
    if(row.release && p.z<=-.200 && v.z<0)row.out??=sample();
   }
  }
  return {hz,lanes,cut,overlap,records:records.map(({row})=>row)};
 } finally {w.free();}
}
const cases=[];
for(const hz of [960,1920]){
 cases.push(trial(hz,[],false));
 for(const lanes of [[-1,1],[0,0],[1,-1]])for(const cut of [false,true])cases.push(trial(hz,lanes,cut));
}
console.log(JSON.stringify(cases,null,2));
