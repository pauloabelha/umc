import {makeExperiment} from './src/simulator/catalog.js';
import {physicalWorld} from './src/backends/physical.js';
import R from '@dimforge/rapier3d-compat';
import fs from 'node:fs';
await R.init();
const ball=R.ColliderDesc.ball(.011).setFriction(0).setRestitution(0),floor=R.ColliderDesc.cuboid(.034,.002,.032596).setFriction(.2).setRestitution(0);
if(ball.frictionCombineRule!==R.CoefficientCombineRule.Average||floor.frictionCombineRule!==R.CoefficientCombineRule.Average||ball.restitution!==0||floor.restitution!==0)throw Error('coefficient source mismatch');
let cases=[];
for(const x of [86,88,90,92,94])for(const pose of ['left','right'])cases.push({x,y:73,z:5,r:11,pose,kind:'nominal'});
for(const x of [86,94])for(const y of [72,74])for(const z of [4,6])for(const r of [10.9,11.1])for(const pose of ['left','right'])cases.push({x,y,z,r,pose,kind:'corner'});
const S=Math.sqrt(170),dt=1/960,az=5*9810*13/(7*170);
const rows=[];
for(const c of cases){
 const e=makeExperiment({component:'t-gate',scale:1,initialState:c.pose});
 e.marble.position=[c.x,c.y,c.z].map(v=>v/1000);e.marble.radius=c.r/1000;
 // For the diagnostic vary radius but keep the source mass; ideal equations
 // independent of mass for homogeneous spheres with I=2mr^2/5.
 const w=await physicalWorld(e.circuit,{timestep:dt});w.addMarble(e.marble);
 const h=55.5+(c.r+2)*S/13+(32.5-c.z)/13;
 const flight=Math.sqrt(2*(c.y-h)/9810);
 const vz0=5*9810*flight*13/(7*170);
 const roll=(Math.sqrt(vz0*vz0+2*az*(50-c.z))-vz0)/az;
 const predicted={elapsed:flight+roll,vt:(vz0+az*roll)*S/13};
 let current=w.snapshot(e.marble.id),crossed=false,k=0;
 try{for(k=1;k<=960;k++){w.step();current=w.snapshot(e.marble.id);if(current.position[2]>=.05){crossed=true;break;}}}finally{w.dispose();}
 const vt=(-current.velocity[1]+13*current.velocity[2])*1000/S;
 const vRotation=c.r*current.angularVelocity[0];
 const normalCenter=(13*(current.position[1]*1000-55.5)+(current.position[2]*1000-32.5))/S;
 const errors={timeMs:Math.abs(current.time-predicted.elapsed)*1000,tangentMmS:Math.abs(vt-predicted.vt),slipMmS:Math.abs(vt-vRotation),normalMm:Math.abs(normalCenter-(c.r+2))};
 const pass=crossed&&errors.timeMs<=2&&errors.tangentMmS<=5&&errors.slipMmS<=5&&errors.normalMm<=.2;
 rows.push({case:c,crossed,tick:k,predicted,observed:{time:current.time,position:current.position,velocity:current.velocity,spin:current.angularVelocity,vt},errors,pass});
}
const stats={attempts:rows.length,crossed:rows.filter(x=>x.crossed).length,passed:rows.filter(x=>x.pass).length,violations:Object.fromEntries(Object.entries({timeMs:2,tangentMmS:5,slipMmS:5,normalMm:.2}).map(([k,v])=>[k,rows.filter(x=>x.errors[k]>v).length])),max:Object.fromEntries(['timeMs','tangentMmS','slipMmS','normalMm'].map(k=>[k,Math.max(...rows.map(x=>x.errors[k]))]))};
fs.writeFileSync('comparison.json',JSON.stringify({coefficient:{ball:ball.friction,floor:floor.friction,combine:'Average',restitution:0},stats,rows},null,2)+'\n');console.log(JSON.stringify(stats,null,2));
