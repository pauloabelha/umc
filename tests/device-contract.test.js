import {vtech} from '../research/vtech/lab/booklet/library/vtech.mjs';
import assert from 'node:assert/strict';
import test from 'node:test';
import {Component} from '../src/component.js';
import {straightTrack} from '../src/components/straight-track.js';
import {describeTransport} from '../research/vtech/lab/booklet/library/transport.mjs';
import {device, deviceNames} from '../research/vtech/lab/booklet/library/device.mjs';
import {preview} from '../research/vtech/lab/booklet/mechanisms/assembly.mjs';

// The same client drives each definition without consulting its kind or ID.
// Nested occurrence IDs catch fixture geometry accidentally named for a demo.
function run(rig, inlet, material) {
  rig.drop(material, inlet);
  for (let i = 0; rig.status === 'running' && i < 7000; i++) rig.step();
  assert(['pass', 'waiting'].includes(rig.status));
  return [rig.status, rig.history.at(-1).exit, rig.waiting];
}

test('device preview and installed rig agree with the public transition for every inlet', async () => {
  for (const [i, key] of deviceNames.entries()) {
    const component = device(key, 'installation/' + i);
    assert(component.describe().capabilities.physical);
    const plan = component.compile();
    const logic = component.semantic(), ui = preview(component);
    const world = await component.physics();
    try {
      assert.equal(world.component, component);
      assert.deepEqual(new Set(world.geometry.map(s => s.id)), new Set(plan.leaves.map(l => l.node.id)));
      let n = 0;
      for (const inlet of component.inputs) for (const material of component.inputTypes[inlet]) {
        const result = logic.run({[inlet]: [{id: 'visitor-' + n++, material}]});
        const exit = Object.keys(result.outputs).find(port => result.outputs[port].length);
        const expected = [result.status, exit, result.status === 'waiting' ? material : null];
        assert.deepEqual(run(ui, inlet, material), expected);
        assert.deepEqual(run(world, inlet, material), expected);
      }
    } finally {
      world.dispose();
    }
    assert.throws(() => world.snapshot(), /closed/);
    await assert.rejects(component.physics({cut:'missing.socket'}), /Unknown cut/);
  }
});

test('a declared resident is physically prepared in each independent world', async () => {
  const component = device('barrel', 'short/line', [{id:'helper',material:'B'}], true);
  const a = await component.physics(), b = await component.physics();
  try {
    assert.equal(a.waiting, 'B');
    assert.equal(a.snapshot().balls[0].material, 'B');
    assert.equal(a.history[0].status, 'waiting');
    assert.throws(() => a.drop('B'), /other material/);
    assert.deepEqual(run(a, 'in', 'C'), ['pass', 'out', null]);
    assert.equal(b.waiting, 'B');
    assert.equal(b.history.length, 1);
    assert.equal(b.snapshot().balls[0].material, 'B');
  } finally {
    a.dispose();
    b.dispose();
  }
});

test('transport captions follow the implementation even when renamed after a different part', () => {
  const original = straightTrack();
  const renamed = new Component({...original, name: 'FerryElevator'}).instantiate('rail');
  const info = describeTransport(original, 'fallback');
  assert.deepEqual(info, {source: 'src/components/straight-track.js', transition: 'Pass along the straight rail.'});
  assert.deepEqual(describeTransport(renamed, 'fallback'), info);
  assert.deepEqual(describeTransport(renamed.definition(), 'fallback'), info);
  assert.equal(renamed.describe().presentation.traceColor, 'teal');
  const reference = original.instantiate('rail').definition();
  assert.deepEqual(vtech.profile(renamed.definition()), vtech.profile(reference));
  assert.match(vtech.profile(reference).basis, /track length/);
});
