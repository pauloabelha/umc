import test from 'node:test';
import assert from 'node:assert/strict';
import {physicalCatalog,benchCatalog,makeExperiment} from '../src/simulator/catalog.js';
import {browserItems} from '../src/simulator/component-browser.js';

test('the public shelf separates ten collision models from its sole route-only counter',()=>{
 assert.equal(physicalCatalog.length,11);
 assert.equal(browserItems.length,11);
 assert.deepEqual(browserItems.filter(i=>i.category==='Collision experiments').map(i=>i.id),['two-bit-counter-physical']);
 const routes=browserItems.filter(i=>i.category==='Route experiments');
 assert.deepEqual(routes.map(i=>i.id),['two-bit-counter']);
 for(const item of browserItems) {
  const url=new URL(item.href,'http://localhost');
  const routeOnly=item.id==='two-bit-counter';
  assert.equal(url.searchParams.get('mode'),routeOnly?'semantic':'cpu');
  const {circuit}=makeExperiment({component:item.id});
  assert.equal(circuit.physicalSupported,!routeOnly,item.id);
  if(!routeOnly) assert.deepEqual(circuit.elevationIssues,[],item.id);
 }
});

test('public shelf excludes withdrawn demonstrations and sorts by structural depth',()=>{
 assert.deepEqual(new Set(browserItems.map(i=>i.id)),new Set(benchCatalog.map(i=>i.id)));
 for(const id of ['seven-instruction-lattice','inc-register','shared-register','half-adder','and','jump-machine'])assert.ok(!browserItems.some(i=>i.id===id));
 const others=browserItems.filter(i=>!i.step);
 for(let i=1;i<others.length;i++)assert.ok(others[i-1].level>=others[i].level);
});

test('numbered builds add circulation, one bit, and then open carry',()=>{
 assert.deepEqual(browserItems.filter(i=>i.step).map(i=>[i.step,i.id]),[
  [1,'closed-loop'],[2,'toggle-loop'],[3,'two-bit-carry']
 ]);
});
