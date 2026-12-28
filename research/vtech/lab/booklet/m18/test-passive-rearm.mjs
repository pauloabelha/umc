// Same M18 tray/rail geometry, no active latch, no intervention between pairs.
// Passive damping and center of mass are uncertain model parameters.
// Phase 1 deliberately includes prior failures; phase 2 uses disjoint offsets/gaps.
// The observed release plane is the actual receiver outlet.
import {createM18,DT} from './dynamics.mjs';
const base={balance:2.5,balanceY:-.3,tilt:1.5,lip:.27,friction:.1,receiver:true,smooth:true};
const screen=[
 ['ordinary',-.025,1.25],['ordinary',0,1.5],['metal',-.025,1.75],
 ['metal',0,1.25],['metal',0,1.5],
 ['ordinary',.025,1.75],['metal',.025,1.75]
];
function ballInsideRestTray(ball){
 const p=ball?.position;
 return !!p && !ball.exit && p[0]>=-.99 && p[0]<=1.25 && Math.abs(p[2])<=.59 && p[1]>=-.14 && p[1]<=.8;
}
async function run(p,first,offset,gap,count,phase){
 const s=await createM18(p),second=first==='metal'?'ordinary':'metal';let n=0,passed=0;
 // Fresh initial assembly per independent sequence, not per pair.
 for(let pair=0;pair<count;pair++){
  const index=pair*2,begin=s.tick;s.drop(first,offset);
  for(let k=0;k<Math.round(gap/DT);k++)s.step();
  const a=s.balls[index],retained=ballInsideRestTray(a)&&Math.abs(s.angle)<.05&&Math.abs(s.angularVelocity)<.15;
  const firstState={position:a.position,exit:a.exit,angle:s.angle,omega:s.angularVelocity};
  s.drop(second,-offset);
  let minimumAngle=0,firstExit=null,secondExit=null,readyTick=null;
  for(let k=0;k<Math.round(3/DT);k++){
   s.step();minimumAngle=Math.min(minimumAngle,s.angle);
   const rows=s.balls.slice(index);
   if(firstExit===null&&rows.some(b=>b.exit))firstExit=s.tick-begin;
   if(secondExit===null&&rows.every(b=>b.exit))secondExit=s.tick-begin;
   if(readyTick===null&&secondExit!==null&&Math.abs(s.angle)<.05&&Math.abs(s.angularVelocity)<.15)readyTick=s.tick-begin;
  }
  const rows=s.balls.slice(index),pass=retained&&rows.every(b=>b.exit?.correct)&&Math.abs(s.angle)<.05&&Math.abs(s.angularVelocity)<.15;
  console.log(JSON.stringify({phase,p,first,offset,gap,pair,retained,firstState,minimumAngle,firstExit,secondExit,readyTick,rows,angle:s.angle,omega:s.angularVelocity,pass}));
  n++;if(!pass)break;passed++;s.clearExited();
 }
 s.dispose();return {n,passed};
}
if(process.argv[2]==='validate'){
 const p={...base,...JSON.parse(process.argv[3])};
 for(const first of ['ordinary','metal'])for(const offset of [-.04,-.0125,.0125,.04])for(const gap of [1.375,1.625,2.0])await run(p,first,offset,gap,6,'holdout');
}else{
 // The dwell branch tests a gravity-torque hypothesis: bringing the fixed
 // COM closer to pivot height reduces empty-tray restoring torque at full tip.
 const ys=process.argv[2]==='dwell'?[-.06,-.12,-.18]:[-.24,-.3,-.36];
 for(const damping of [.2,.45,.9])for(const balanceY of ys){
  const p={...base,damping,balanceY};
  for(const [first,offset,gap] of screen)await run(p,first,offset,gap,5,process.argv[2]==='dwell'?'dwell-screen':'screen');
 }
}
