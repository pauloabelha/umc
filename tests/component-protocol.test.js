import assert from 'node:assert/strict';
import test from 'node:test';
import {Component} from '../src/component.js';
import {straightTrack} from '../src/components/straight-track.js';
import {parallel} from '../src/wiring.js';
import {TransitionError} from '../src/transition-error.js';
import {describe} from '../research/vtech/lab/booklet/library/index.mjs';
import {newRun} from '../research/vtech/lab/booklet/model.mjs';
import {chapterFor} from '../research/vtech/lab/booklet/run-presentation.mjs';

const marble = {id: 'ball', material: 'C'};
const guide = (id, options = {}) => Component.leaf({
  id, kind: 'RF-bit', inputs: ['in'], outputs: ['out'],
  receive: ({token}) => ({held: [], output: 'out', emitted: [token]}),
  ...options,
});

test('one client can inspect, execute, compile, render and simulate a part, placement or board', async () => {
  const raw = straightTrack(), instance = raw.instantiate('custom');
  for (const node of [raw, instance, parallel('board', instance)]) {
    const view = node.describe();
    const [input] = view.inputs, [output] = view.outputs;
    assert(view.capabilities.physical);
    const result = node.semantic().run({[input]: [marble]});
    assert.equal(result.outputs[output][0], marble);
    assert.equal(node.compile().leaves[0].path[0], view.id);
    const row = node.transitionTable().find(r => r.arrivals[0].token.material === 'C');
    assert.equal(row.exits[0].port, output);
    assert.equal(node.render(null, {record: row}).record, row);
    assert.equal(node.render(null, {renderer: part => part.describe()}), view);
    const rig = await node.physics();
    try {
      Component.assertInterface(node, rig.component);
      assert.deepEqual(rig.snapshot().marbles, []);
      rig.addMarble({id: 'ball', position: [.02, .02, 0]});
      rig.step();
      const snapshot = rig.snapshot();
      assert(snapshot.time > 0);
      assert.deepEqual(snapshot.marbles, [rig.snapshot('ball')]);
    } finally {
      rig.dispose();
    }
  }
});

test('a custom installation is checked and never leaks into a larger ideal composition', async () => {
  let installs = 0, disposed = 0;
  const install = (component, {replace = component} = {}) => {
    installs++;
    return {component: replace, step() {}, snapshot() {}, dispose() { disposed++; }};
  };
  const node = guide('original', {install, display: (part, host) => [part.id, host]});
  assert.deepEqual(node.render('mount', {view:'installation'}), ['original', 'mount']);
  assert(node.describe().capabilities.physical);
  const session = await node.physics();
  session.dispose();
  await assert.rejects(node.physics({replace: guide('original', {outputs: ['bad']})}), /changed outputs/);
  await assert.rejects(node.physics({replace: guide('original', {inputTypes: {in: ['B']}})}), /changed inputTypes/);
  for (const unavailable of [
    parallel('larger', node), Component.unplace(node), guide('disabled', {install, physicalSupported: false}),
  ]) {
    assert.equal(unavailable.describe().capabilities.physical, false);
    await assert.rejects(unavailable.physics(), /Incomplete physical placement/);
    assert.throws(() => unavailable.render(null, {view:'installation'}), /Unsupported/);
  }
  assert.equal(installs, 3);
  assert.equal(disposed, installs);
});

test('qualified launches distinguish repeated local IDs without parsing slashes', () => {
  const q = guide('q');
  const board = parallel('root', parallel('left', q), parallel('a/b', q));
  const {path} = board.compile().leaves[1];
  assert.deepEqual(path, ['root', 'a/b', 'q']);
  assert.throws(() => Component.startAt(board, 'q.in', marble), /Ambiguous/);
  assert.throws(() => Component.startAt(board, {path: ['root', 'a', 'b', 'q'], port: 'in'}, marble), /Unknown/);
  const seeded = Component.startAt(board, {path, port: 'in'}, marble);
  assert.deepEqual(board.semantic(seeded).step().outputs, {'left/q/out': [], 'a/b/q/out': [marble]});
  const loaded = parallel('loaded', guide('q', {held: [marble]}));
  assert.throws(() => Component.startAt(loaded, 'q.in', marble), /Duplicate marble/);
});

test('a transition table reports declared refusals and propagates programming errors', () => {
  const reject = error => guide('gate', {receive() { throw error; }});
  const refused = reject(new TransitionError('Unsupported request', 'Refused'));
  assert.equal(refused.transitionTable()[0].error, 'Refused');
  const bug = new Error('mixed pair');
  assert.throws(() => reject(bug).transitionTable(), e => e === bug);
});

test('a loaded program uses the same boundary, reports a bounded step and declines missing physics', async () => {
  const node = describe(newRun(chapterFor('not'), [0]));
  assert.deepEqual(node.render().outputs, ['halt', 'fault']);
  assert.equal(node.describe().capabilities.physical, false);
  await assert.rejects(node.physics(), /Incomplete physical placement/);
  const [row] = node.transitionTable('protocol');
  assert.equal(row.rounds, 1);
  assert.equal(row.status, 'running');
  assert.equal(node.semantic().step({in: [marble]}).status, row.status);
  assert.deepEqual(node.compile({atomic: part => part === node}).leaves[0].path, [node.id]);
});

test('public admissions use retained readiness and keep the preparation inlet private', async () => {
  const {device} = await import('../research/vtech/lab/booklet/library/device.mjs');
  const {rfBit} = await import('../research/vtech/lab/booklet/library/rf-bit.mjs');
  for (const node of [device('barrel', 'test'), rfBit(0, 1)]) {
    const world = await node.physics();
    try {
      const controls = node.admissions(world);
      assert.throws(() => controls.send('helper', 'B'), /Unknown inlet/);
      if (controls.canPrepare()) {
        assert.deepEqual(controls.allowed(), []);
        controls.prepare();
      } else {
        const [port] = controls.allowed('B');
        controls.send(port, 'B');
      }
      assert.deepEqual(controls.allowed('C'), []);
      assert.equal(world.status, 'running');
    } finally { world.dispose(); }
  }
});
