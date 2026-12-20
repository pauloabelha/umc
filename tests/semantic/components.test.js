import test from 'node:test';
import assert from 'node:assert/strict';
import {componentCatalog,makeExperiment} from '../../src/simulator/catalog.js';
import {channel} from '../../src/components/channel.js';
import {toggleLineSwitch} from '../../src/components/toggle-line-switch.js';
import {passSemantically} from '../../src/backends/semantic.js';

// Independent table: never use the implementation to predict a branch.
const tracks={
  StraightTrack:['in'],Curve90:['in'],Ramp:['in'],FerryElevator:['in'],
  MergeTrack:['left','right'],CompletionMerge:['branch','in'],
  CompletionTrack:['in'],LatticeElevator:['in'],ReturnTrack:['in'],
  Merge:['bypass','left','right'],Track:['in'],Bypass:['in'],
  ReturnJunction:['left','right'],'Bare channel':['in'],
  PassiveCollector:['low','high-left','high-right'],BeveledFerrySeam:['in'],PinnedReturnRibbon:['in']
};
const contracts={
  ...Object.fromEntries(Object.entries(tracks).map(([name,inputs])=>[name,
    {inputs,states:[null],expected:()=>['out',null]}])),
  TGate:{inputs:['in'],states:['left','right'],
    expected:(_,state)=>state==='left'?['left','right']:['right','left']},
  'Toggle line / toggle switch':{inputs:['lineIn','switchIn'],states:[false,true],
    expected:(input,state)=>[input==='lineIn'?'lineOut':state?'one':'zero',!state]}
};
const examples=[...componentCatalog.map(({id})=>[id,makeExperiment({component:id}).circuit.instances]),
  ['bare-channel',[channel({name:'Bare channel',points:[[0,0,0],[0,0,.12]]}).instantiate('bare')]],
  ['ideal-toggle',[toggleLineSwitch().instantiate('toggle')]]];
const actualNames=[...new Set(examples.flatMap(([,instances])=>instances.map(i=>i.component.name)))].sort();

test('every registered primitive family has an explicit semantic contract',()=>{
  assert.deepEqual(actualNames,Object.keys(contracts).sort());
  for(const [name,contract] of Object.entries(contracts)) {
    const observed=new Set(examples.flatMap(([,instances])=>instances.filter(i=>i.component.name===name)
      .flatMap(i=>Object.keys(i.component.ports).filter(p=>i.component.ports[p].direction==='input'))));
    assert.deepEqual([...observed].sort(),[...contract.inputs].sort(),name);
  }
});

for(const name of actualNames) test(`${name}: each catalog instance, inlet, starting state and speed`,()=>{
  let checked=0;
  for(const [example,instances] of examples) for(const instance of instances.filter(i=>i.component.name===name)) {
    const contract=contracts[name], context=`${example}/${instance.id}`;
    const inputs=contract.inputs.filter(p=>instance.component.ports[p]);
    for(const state of contract.states) for(const input of inputs) for(const speed of [.25,1,4]) {
      const marble={id:'m',payload:{case:context,value:17}};
      const result=passSemantically(instance,marble,input,{speed,state});
      const [output,after]=contract.expected(input,state);
      assert.equal(result.component,instance.id,context);
      assert.equal(result.input,input,context);
      assert.equal(result.output,output,context);
      assert.equal(result.state??null,after,context);
      assert.equal(result.duration,instance.component.expectedDuration/speed,context);
      assert.deepEqual(result.marble,{id:'m',payload:{case:context,value:17}},context);
      assert.deepEqual(marble,{id:'m',payload:{case:context,value:17}},context);
      checked++;
    }
    const wrongSide=Object.keys(instance.component.ports).find(p=>instance.component.ports[p].direction==='output');
    assert.throws(()=>passSemantically(instance,{id:'m'},wrongSide),/input/i,context);
    assert.throws(()=>passSemantically(instance,{id:'m'},'not-an-input'),/input/i,context);
  }
  assert(checked>0);
});
