import {m08Dynamics} from './dynamics.mjs';
// Predeclared vertical-release speed sweep; intermediate speed held out.
// Each world has 4 consecutive calls unless the observed contract fails.
for(const start of [0,1])for(const speed of [0,.6,.3])for(const x of [-.025,0,.025]){
 const p={start,speed,x,z:0,spin:[0,0,0],requests:4,split:speed===.3?'heldout':'development'};
 const s=await m08Dynamics(start);
 try{
  for(let i=0;i<p.requests;i++){
   const old=s.pose;s.drop({x,z:0,velocity:[0,-speed,0],spin:p.spin});
   for(let tick=0;tick<3000&&!s.ready;tick++)s.step();
   const e=s.events.at(-1);
   const pass=s.ready&&e?.marble===i+1&&e.oldPose===old&&e.pose===1-old&&e.out===1-old;
   console.log(JSON.stringify({p,i,old,pass,ready:s.ready,mechanism:s.mechanism,admission:s.admission,exit:s.exit,row:s.ready?e:null,final:s.currentMeasurement}));
   if(!pass)break;
  }
 }finally{s.dispose()}
}
