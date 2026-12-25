import assert from 'node:assert/strict';
import {BoundAssembly} from './bound-assembly.mjs';
import {projectBoundScene} from './bound-scene.mjs';
import {makeCounterFixture} from './counter-fixture.mjs';
const a=new BoundAssembly(makeCounterFixture().circuit,{entry:{component:'bit-0',port:'in'}});
const projection=projectBoundScene(a),ids=new Set(projection.partIds);
assert.equal(ids.size,19);
for(const p of projection.records){assert.ok(p.parts.length>0);assert.ok(p.cells.size>0);assert.ok(p.parts.every(f=>f.owners[0]===p.id));}
assert.ok(projection.modelFaces.length>0&&projection.latticeFaces.length>0);
assert.ok(projection.latticeFaces.every(f=>f.owners.every(id=>ids.has(id))));
const first=a.step();
assert.equal(first.component,'bit-0');
const next=projectBoundScene(a);
assert.deepEqual(next.partIds,projection.partIds);
const oldRocker=projection.records.find(p=>p.id==='bit-0').parts;
const newRocker=next.records.find(p=>p.id==='bit-0').parts;
assert.notDeepEqual(oldRocker,newRocker);
assert.deepEqual(projection.records.find(p=>p.id==='lift').parts,next.records.find(p=>p.id==='lift').parts);
console.log('PASS both views of the same 19 actual model instances:',projection.occupied,'occupied cells,',projection.shared,'shared coarse cells; no separate coordinates.');
