import assert from 'node:assert/strict';
import {Circuit} from '../../../src/circuit.js';
import {BoundAssembly} from './bound-assembly.mjs';
import {collectorAdderBlueprint} from './collector-adder-blueprint.mjs';
import {m03CollectorModel,t10SpiralModel} from './m03-t10-model.mjs';
import {projectBoundScene} from './bound-scene.mjs';
const bowl=m03CollectorModel(),spiral=t10SpiralModel();
const wires=[{from:{component:'bowl',port:'out'},to:{component:'spiral',port:'in'}}];
const circuit=new Circuit([bowl.instantiate('bowl'),spiral.instantiate('spiral')],{connections:wires});
for(const entry of ['left','right']){
 const a=new BoundAssembly(circuit,{entry:{component:'bowl',port:entry},externalInputs:[{component:'bowl',port:'left'},{component:'bowl',port:'right'}],externalOutputs:[{component:'spiral',port:'out'}]});
 assert.deepEqual(a.step().next,{component:'spiral',port:'in'});assert.equal(a.step().halted,true);
 const s=projectBoundScene(a);assert.deepEqual(s.partIds,['bowl','spiral']);assert.ok(s.occupied>0);
}
let total=0;
for(let a=0;a<8;a++)for(let b=0;b<8;b++){
 const g=collectorAdderBlueprint(a,b),states=new Map([...g.defs].map(([id,d])=>[id,d.initialState])),out=new Map(g.wires.map(w=>[w.from.component+'/'+w.from.port,w.to]));
 let p=g.entry,n=0,exit;
 while(p){
  assert.ok(++n<250);
  const d=g.defs.get(p.component),r=d.semantic({input:p.port,state:states.get(p.component),marble:{id:'control'}});
  if(Object.hasOwn(r,'state'))states.set(p.component,r.state);
  exit=p.component+'/'+r.output;p=out.get(exit);
 }
 assert.equal(exit,g.halt.component+'/'+g.halt.port);
 assert.equal([0,1,2,3].reduce((s,i)=>s+(states.get('s'+i)==='right'?1<<i:0),0),a+b);
 total+=n;
}
console.log('PASS 64 model-graph cases,',total,'primitive visits; independent modeled M03/T10 stack exact port join and same-source views, NOT stock qualification.');
