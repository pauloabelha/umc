import assert from 'node:assert/strict';
import {fixtureWindows} from '../../../../../book/fixtures.mjs';
import {fixtureComponent} from '../../../../../book/fixture-components.mjs';
import {fixtureModel} from '../../booklet/library/fixture-model.mjs';
import {simpleExperiment} from '../../booklet/loop/simple.mjs';
const source=simpleExperiment(),address=fixtureWindows['component-transport'];
for(const profile of address.profiles){
  const node=fixtureComponent(address,profile,source), plan=node.compile();
  const leaves=plan.leaves.map(({node})=>node.placement);
  assert.deepEqual(leaves,profile.path.map(id=>source.circuit.instances.find(p=>p.id===id)));
  const ports=leaves.map(p=>({id:p.id,in:source.circuit.port(p.id,'in').position,out:source.circuit.port(p.id,'out').position}));
  if(profile.id==='level')assert(ports.every(p=>Math.abs(p.out[1]-p.in[1])<1e-10));
  if(profile.id==='descending')assert(ports.some(p=>p.out[1]<p.in[1])&&ports.every(p=>p.out[1]<=p.in[1]+1e-10));
  if(profile.id==='ascending')assert(ports.some(p=>p.out[1]>p.in[1]));
  const semantics=[];
  const session=node.semantic();
  for(const material of ['B','C'])for(let j=0;j<8;j++){
    const m={id:material+j,material},r=session.run({in:[m]});
    assert(r.ready);assert.deepEqual(r.outputs.out,[m]);
    assert.deepEqual(r.events.map(e=>e.id),profile.path);
    semantics.push({material,id:m.id,contacts:r.events.map(e=>e.id+'.'+e.output),out:r.outputs.out});
  }
  const run=await fixtureModel(node,'physics').open();
  try{
    for(let j=0;j<8;j++){
      run.start();let s;
      for(let i=0;i<1000;i++){s=run.step(64);if(s.status!=='running')break}
      assert(s.result);
      if(s.result.status==='fail')break;
    }
    // The declared source path and each publicly measured outcome are
    // recorded; no backwards adjustment or re-release at a seam.
    console.log(JSON.stringify({profile:profile.id,ports,semantic:semantics,physical:run.events}));
  }finally{run.dispose()}
}
