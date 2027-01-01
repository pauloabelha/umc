// Synthetic fixture for the INTERFACE, not a model of the VTech barrel.
// A real part must supply and validate its own local outcomes and handoffs.
import assert from 'node:assert/strict';
import {mechanicalComponent,composeNetwork} from '../src/mechanics/contract.js';
import {straightTrack} from '../src/components/straight-track.js';
const M=(material)=>({material,position:[0,0,0],velocity:[1,0,0],spin:[0,0,0]});
const barrel=mechanicalComponent({definition:{id:'barrel',inputs:['in'],outputs:['out']},transition:(held,e)=>[held?
 {state:null,readyAt:e.time+1,outputs:[{port:'out',time:e.time+.2,marble:held},{port:'out',time:e.time+.4,marble:e.marble}]}:
 {state:e.marble,readyAt:e.time+.1,outputs:[]}]});
const sorter=mechanicalComponent({definition:{id:'sorter',inputs:['in'],outputs:['B','C']},transition:(s,e)=>[
 {state:s,readyAt:e.time+.05,outputs:[{port:e.marble.material,time:e.time+.05,marble:e.marble}]}]});
const net=composeNetwork([barrel,sorter],[{from:{component:'barrel',port:'out'},to:{component:'sorter',port:'in'},handoff:e=>({...e,time:e.time+.1})}]);
const initial={state:{barrel:null,sorter:null},readyAt:{barrel:0,sorter:0}};
const [a]=net.run(initial,[{component:'barrel',port:'in',time:0,marble:M('B')}]);
assert.equal(a.status,'ready');assert.equal(a.outputs.length,0);assert.equal(a.state.barrel.material,'B');
const [b]=net.run(a,[{component:'barrel',port:'in',time:1,marble:M('C')}]);
assert.equal(b.status,'ready');assert.equal(b.state.barrel,null);assert.deepEqual(b.outputs.map(o=>o.port),['B','C']);
assert.equal(b.readyTime,2);
const [collision]=net.run(initial,[{component:'barrel',port:'in',time:0,marble:M('B')},{component:'barrel',port:'in',time:0,marble:M('C')}]);
assert.equal(collision.status,'unsupported-overlap');
const [busy]=net.run(initial,[{component:'barrel',port:'in',time:0,marble:M('B')},{component:'barrel',port:'in',time:.05,marble:M('C')}]);
assert.equal(busy.status,'unsupported-overlap');
const nondet=mechanicalComponent({definition:{id:'N',inputs:['in'],outputs:['0','1']},transition:(s,e)=>['0','1'].map(port=>({state:s,readyAt:e.time+1,outputs:[{port,time:e.time+1,marble:e.marble}]}))});
const alternatives=composeNetwork([nondet],[]).run({state:{N:null},readyAt:{N:0}},[{component:'N',port:'in',time:0,marble:M('B')}]);
assert.deepEqual(alternatives.map(x=>x.outputs[0].port).sort(),['0','1']);
const stockModel=straightTrack().instantiate('actual-track');
const modelBinding=mechanicalComponent({definition:stockModel,transition:()=>[]});
assert.equal(modelBinding.definition,stockModel);
assert.deepEqual(modelBinding.inlets,['in']);assert.deepEqual(modelBinding.outlets,['out']);
// This actual model is deliberately unqualified: no invented transfer law.
assert.deepEqual(modelBinding.step(null,{port:'in',time:0,marble:M('B')}),[]);
console.log('Physical interface: zero and multiple emissions, retained state, readiness, overlapping arrivals, finite alternative outcomes pass');

// Derive the topology from a genuine recursive UMC assembly.
import {leaf,compose} from '../src/assembly.js';
import {bindAssembly} from '../src/mechanics/contract.js';
const makeLeaf=(id,outputs)=>leaf({id,kind:'synthetic',inputs:['in'],outputs,receive:()=>({})});
const lb=makeLeaf('barrel',['out']),ls=makeLeaf('sorter',['B','C']);
const root=compose({id:'pair',kind:'synthetic',inputs:['in'],outputs:['B','C'],children:[lb,ls],wires:[
 {from:'pair.in',to:'barrel.in'},{from:'barrel.out',to:'sorter.in'},
 {from:'sorter.B',to:'pair.B'},{from:'sorter.C',to:'pair.C'}]});
const boundBarrel=mechanicalComponent({definition:lb,transition:(s,e)=>barrel.step(s,e)});
const boundSorter=mechanicalComponent({definition:ls,transition:(s,e)=>sorter.step(s,e)});
const pair=bindAssembly(root,new Map([['barrel',boundBarrel],['sorter',boundSorter]]),
 ()=>e=>({...e,time:e.time+.1}));
const [first]=pair.step(initial,{port:'in',time:0,marble:M('B')});
assert.equal(first.outputs.length,0);
const [second]=pair.step(first.state,{port:'in',time:1,marble:M('C')});
assert.deepEqual(second.outputs.map(o=>o.port),['B','C']);
assert.equal(second.readyAt,2);
assert.equal(second.state.state.barrel,null);
const failed=mechanicalComponent({definition:{id:'failure',inputs:['in'],outputs:['out']},transition:()=>[{status:'failed',reason:'jam'}]});
const [f]=composeNetwork([failed],[]).run({state:{failure:null},readyAt:{failure:0}},[{component:'failure',port:'in',time:0,marble:M('B')}]);
assert.equal(f.status,'failed');assert.equal(f.failure.reason,'jam');
