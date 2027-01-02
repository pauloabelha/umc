// Fresh holdout after 0.5 s phase lattice; no parameter tuning.
import {describe} from '../../booklet/library/index.mjs';
import {simpleExperiment} from '../../booklet/loop/simple.mjs';
const node=describe(null,'simple-loop',simpleExperiment()).children.find(n=>n.id==='elevator');
const dt=1/960;
const phases=Array.from({length:16},(_,i)=>.25+.5*i);
// Exact start of repeat failure and same phase after 3 rotor periods.
const starts=[...phases,7.20625,31.20625];
for(const start of starts){
  const rig=await node.physics();
  try{
    for(let i=0;i<Math.round(start/dt);i++)rig.step();
    const t=rig.snapshot().time;
    node.admissions(rig).send('in','B');
    let ticks=0;while(rig.status==='running'&&ticks++<40000)rig.step();
    const result=rig.history.at(-1);
    console.log(JSON.stringify({requested:start,start:t,phase:t%8,ticks,result,duration:result.time-t}));
  }finally{rig.dispose()}
}
