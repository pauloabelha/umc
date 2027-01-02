import {describe} from '../../booklet/library/index.mjs';
import {simpleExperiment} from '../../booklet/loop/simple.mjs';
import assert from 'node:assert/strict';

const source=describe(null,'simple-loop',simpleExperiment());
const all=n=>[n,...n.children.flatMap(all)];
const ids=['top-track','ramp','elevator'];
const parts=ids.map(id=>all(source).find(n=>n.id===id));
const dt=n=>1/(60*Math.max(4,n.describe().subdivisions));
const max=40000;
function step(rig,n) {for(let i=0;i<n;i++)rig.step()}
function attempt(node,rig,material){
  const controls=node.admissions(rig);
  assert(controls.choices().some(c=>c.port==='in'&&c.material===material));
  const start=rig.snapshot().time;controls.send('in',material);
  let ticks=0;
  while(rig.status==='running'&&ticks++<max)rig.step();
  const result=rig.history.at(-1);
  assert(result&&result.material===material);
  return {start,ticks,phase:start%8,result,duration:result.time-start};
}
for(const node of parts){
  const B=node.describe();
  const semantic=node.semantic();
  for(const material of ['B','C']){
    const out=semantic.run({in:[{id:material,material}]});
    assert.equal(out.outputs.out.length,1);
    assert.equal(out.outputs.out[0].material,material);
  }
  console.log(JSON.stringify({kind:'component',id:node.id,fixture:B.fixture,frames:node.frames,dt:dt(node),semantic:'B,C preserve material'}));
  const rig=await node.physics();
  try{
    for(let i=0;i<8;i++){
      const result=attempt(node,rig,i%2?'C':'B');
      console.log(JSON.stringify({kind:'repeat',id:node.id,i,...result}));
      if(result.result.status!=='pass')break;
    }
  }finally{rig.dispose()}
}
const wheel=parts.find(n=>n.id==='elevator');
for(const material of ['B','C']){
  for(let phase=0;phase<8;phase+=.5){
    const rig=await wheel.physics();
    try{
      step(rig,Math.round(phase/dt(wheel)));
      const result=attempt(wheel,rig,material);
      console.log(JSON.stringify({kind:'phase',id:wheel.id,requestedPhase:phase,...result}));
    }finally{rig.dispose()}
  }
}
