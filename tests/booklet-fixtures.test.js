import test from 'node:test';
import assert from 'node:assert/strict';
import {Component} from '../src/component.js';
import {Circuit} from '../src/circuit.js';
import {straightTrack} from '../src/components/straight-track.js';
import {fixtureModel} from '../research/vtech/lab/booklet/library/fixture-model.mjs';
import {describe} from '../research/vtech/lab/booklet/library/index.mjs';
import {simpleExperiment} from '../research/vtech/lab/booklet/loop/simple.mjs';
const descendants=n=>[n,...n.children.flatMap(descendants)];
const root=describe(null,'simple-loop',simpleExperiment());

async function verify(component,mode,repeats){
  const run=await fixtureModel(component,mode).open();
  try{
    assert.equal(run.exp.parts[0].id,component.placement?.id??component.compile().leaves[0].node.placement.id);
    for(let i=0;i<repeats;i++){
      run.start();
      let state;
      for(let j=0;j<1000;j++){state=run.step(64);if(state.status!=='running')break}
      assert.equal(state.result.status,'pass');
      assert.equal(state.result.exit,component.outputs[0]);
      assert.equal(state.drops,i+1);
    }
    assert.equal(run.events.length,repeats);
    assert(Number.isFinite(run.events.at(-1).time));
  }finally{run.dispose()}
}
test('Book fixture uses the exact source transport occurrences and independent engines',async()=>{
  for(const id of ['top-track','ramp','elevator']){
    const node=descendants(root).find(n=>n.id===id);
    assert(node.describe().capabilities.physical);
    await verify(node,'semantic',2);
    await verify(node,'physics',1);
  }
});
test('Book fixture renders an arbitrary two-track composite without a new case',async()=>{
  const rail=straightTrack({length:.30});
  const a=rail.instantiate('first');
  const b=rail.instantiate('second',{position:[.30,0,0]});
  const circuit=new Circuit([a,b],{connections:[{from:{component:'first',port:'out'},to:{component:'second',port:'in'}}]});
  const composite=circuit.contract({id:'unregistered-path',entries:{feed:'first.in'},exits:{take:'second.out'}});
  // The root may choose the default output name, but the adapter reflects it.
  assert.equal(composite.compile().leaves.length,2);
  await verify(composite,'semantic',2);
  await verify(composite,'physics',2);
});
test('Book fixture refuses a missing physical placement instead of inventing one',()=>{
  const leaf=Component.leaf({id:'unknown',inputs:['in'],outputs:['out'],receive:({token,value,held})=>({value,held,output:'out',emitted:[token]})});
  assert.throws(()=>fixtureModel(leaf,'physics'),/Incomplete physical placement/);
});

test('Transport chapter projects exact connected source occurrences and observes each logical contact',async()=>{
  const {fixtureWindows}=await import('../book/fixtures.mjs');
  const {fixtureComponent,sourcePath}=await import('../book/fixture-components.mjs');
  const address=fixtureWindows['component-transport'], exp=simpleExperiment();
  assert.throws(()=>sourcePath(exp.circuit,['ramp','elevator'],'bad'),/No source connection/);
  for(const profile of address.profiles){
    const node=fixtureComponent(address,profile,exp);
    const plan=node.compile();
    assert.equal(plan.leaves.length,3);
    assert.deepEqual(plan.leaves.map(({node})=>node.placement),profile.path.map(id=>exp.circuit.instances.find(p=>p.id===id)));
    assert.equal(plan.links.length,2);
    const run=await fixtureModel(node,'semantic').open();
    try{
      for(let j=0;j<2;j++){
        run.start();
        for(let i=0;i<3;i++){
          const state=run.step(1);
          assert.equal(state.status,i===2?'ready':'running');
          assert.equal(run.read(state).data.contacts,profile.path.slice(0,i+1).map(id=>id+'.out').join(','));
        }
        assert.deepEqual(run.events.at(-1).contacts,profile.path.map(id=>id+'.out'));
      }
    }finally{run.dispose()}
    const physical=await fixtureModel(node,'physics').open();
    try{
      physical.start();let s;
      for(let i=0;i<1000;i++){s=physical.step(64);if(s.status!=='running')break}
      if(profile.id==='descending'){
        assert.equal(s.result.status,'fail');
        assert.equal(s.result.reason,'escaped');
        assert.equal(s.result.exit,null);
        physical.start();assert.equal(physical.snapshot().drops,1); // no hiding the failed drop
      }else{
        assert.equal(s.result.status,'pass');assert.equal(s.result.exit,'out');
      }
    }finally{physical.dispose()}
  }
});
