import assert from 'node:assert/strict';
import {BoundAssembly} from './bound-assembly.mjs';
import {makeCounterFixture} from './counter-fixture.mjs';
import {Circuit} from '../../../src/circuit.js';
const entry={component:'bit-0',port:'in'};
let passages=0;
for(let initial=0;initial<4;initial++){
 const {circuit}=makeCounterFixture(initial);
 const a=new BoundAssembly(circuit,{entry});
 assert.equal(a.manifest.parts.length,19);
 assert.equal(a.manifest.wires.length,21);
 assert.equal(a.manifest.parts.filter(p=>p.name==='FerryElevator').length,4);
 const ids=a.scene().map(p=>p.id);
 let states=0;
 for(let lap=0;lap<8;lap++){
  const visited=[];do{
   const e=a.step();visited.push(e.component);passages++;
   assert.equal(e.halted,false);
   const p=a.manifest.parts.find(p=>p.id===e.component);
   assert.deepEqual(e.exitFrame,p.ports[e.output]);
   const n=a.manifest.parts.find(p=>p.id===e.next.component);
   assert.deepEqual(e.exitFrame.position.map((v,i)=>Math.abs(v-n.ports[e.next.port].position[i])<1e-9),[true,true,true]);
   assert.deepEqual(a.scene().map(p=>p.id),ids);
   assert.ok(visited.length<30);
  }while(a.cursor.component!==entry.component);
  assert.equal(visited.filter(p=>p.startsWith('lift')).length,4);
  states+=(a.state['bit-0']==='right'?1:0)+(a.state['bit-1']==='right'?2:0);
  assert.equal((a.state['bit-0']==='right'?1:0)+(a.state['bit-1']==='right'?2:0),(initial+lap+1)%4);
 }
 assert.equal(states,12);
 const cut=new Circuit(circuit.instances,{connections:circuit.connections.slice(1)});
 assert.throws(()=>new BoundAssembly(cut,{entry}),/Unconnected/);
}
console.log('PASS 32 modeled counter laps, '+passages+' explicit leaf passages; all exact port joins and cut negatives checked. Not a stock qualification or an adder.');
