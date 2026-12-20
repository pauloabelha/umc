import test from 'node:test';
import assert from 'node:assert/strict';
import {physicalCatalog,benchCatalog,makeExperiment} from '../src/simulator/catalog.js';
import {browserItems} from '../src/simulator/component-browser.js';

test('the public shelf separates seven collision models from its sole route-only counter',()=>{
 assert.equal(physicalCatalog.length,10);
 assert.equal(browserItems.length,8);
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
 for(const id of ['seven-instruction-lattice','inc-register','shared-register','toggle-loop','half-adder','and','jump-machine'])assert.ok(!browserItems.some(i=>i.id===id));
 for(let i=1;i<browserItems.length;i++)assert.ok(browserItems[i-1].level>=browserItems[i].level);
});
