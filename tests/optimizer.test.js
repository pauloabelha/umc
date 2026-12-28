import {test} from 'node:test';
import assert from 'node:assert/strict';
import {leaf, compose} from '../src/assembly.js';
import {optimize, routesOf} from '../src/optimizer.js';
import {drops, dropTrack} from '../research/vtech/lab/booklet/compact/drops.mjs';
import {planChapter, optimizedLoop, checkLoop} from '../research/vtech/lab/booklet/library/optimize.mjs';
import {lessons, newRun} from '../research/vtech/lab/booklet/model.mjs';
import {describe} from '../research/vtech/lab/booklet/library/index.mjs';
const pass = (id, props = {}) =>
  leaf({
    id,
    kind: 'plain',
    inputs: ['in'],
    outputs: ['out'],
    receive: ({token}) => ({value: null, output: 'out', emitted: [token], held: []}),
    ...props,
  });
function pair(a = pass('a'), b = pass('b'), pending = {}) {
  return compose({
    id: 'root',
    kind: 'pair',
    inputs: ['x', 'y'],
    outputs: ['z'],
    pending,
    children: [a, b, pass('m', {inputs: ['x', 'y']})],
    wires: [
      {from: 'root.x', to: 'a.in'},
      {from: 'root.y', to: 'b.in'},
      {from: 'a.out', to: 'm.x'},
      {from: 'b.out', to: 'm.y'},
      {from: 'm.out', to: 'root.z'},
    ],
  });
}
const policy = {
  serialized: true,
  transparent: (n) => n.kind === 'plain',
  lift: {id: 'up', rise: 3},
  drops: [
    {id: 'down', fall: 1},
    {id: 'steep', fall: 2},
  ],
};
test('one free join per common destination, integer rise and exact discrete descent', () => {
  const root = pair();
  for (let x = -3; x <= 9; x++)
    for (let y = -3; y <= 9; y++) {
      const q = optimize(root, {...policy, riseNeeded: ({from}) => (from === 'root.x' ? x : y)});
      assert.equal(q.stages, Math.ceil(Math.max(0, x, y) / 3));
      assert.equal(q.node.children.filter((n) => n.kind === 'Join').length, 1);
      for (const input of ['x', 'y'])
        for (const material of ['B', 'C']) {
          const t = {id: 'p', material};
          let r = q.node.step({[input]: [t]});
          while (!r.ready) r = q.node.step({}, r.state);
          assert.strictEqual(r.outputs.z[0], t);
        }
    }
  assert.throws(() => optimize(root, {...policy, riseNeeded: () => 1.5}), /integer/);
  assert.throws(() => optimize(root, {...policy, drops: [], riseNeeded: () => 1}), /exact/);
});
test('refuse scheduled, stateful, swallowing, in-flight and unobserved rewrites', () => {
  assert.throws(() => optimize(pair(), {...policy, serialized: false}), /serialized/);
  assert.throws(() => optimize(pair(pass('a', {initial: 0})), policy), /stateless/);
  const trap = pass('a', {
    receive: ({token}) => ({value: null, output: null, held: [token], emitted: []}),
  });
  assert.throws(() => optimize(pair(trap), policy), /identity/);
  assert.throws(
    () => optimize(pair(undefined, undefined, {'a.in': [{id: 's', material: 'B'}]}), policy),
    /flight/,
  );
  const loop = compose({
    id: 'root',
    kind: 'cycle',
    inputs: [],
    outputs: [],
    children: [pass('a')],
    wires: [{from: 'a.out', to: 'a.in'}],
  });
  assert.throws(() => routesOf(loop, policy), /Unobserved/);
});
test('two externally distinguishable outputs cannot be identified', () => {
  const n = compose({
    id: 'r',
    kind: 'split',
    children: [pass('p'), pass('q')],
    inputs: ['a', 'b'],
    outputs: ['s', 't'],
    wires: [
      {from: 'r.a', to: 'p.in'},
      {from: 'r.b', to: 'q.in'},
      {from: 'p.out', to: 'r.s'},
      {from: 'q.out', to: 'r.t'},
    ],
  });
  const result = optimize(n, {...policy, riseNeeded: () => 1});
  assert.equal(result.stages, 2);
  assert.deepEqual(
    result.after.routes.map((r) => r.to),
    ['r.s', 'r.t'],
  );
});
test('manual spans and falls are discrete and stock fit is unclaimed', () => {
  assert.deepEqual(
    drops.map((d) => [d.id, d.span, d.fall]),
    [
      ['T-08', 1, 1],
      ['T-15', 3, 2],
      ['T-12', 4, 5],
    ],
  );
  for (const {id, span, fall, envelope} of drops) {
    const c = dropTrack(id, 0.06);
    assert.deepEqual(envelope, [span, 1, fall + 1]);
    const y = (p) => c.ports[p].position[1];
    assert.equal(y('in') - y('out'), fall * 0.06);
    assert.equal(c.evidence.dropLeaf, id);
  }
  assert.throws(() => dropTrack('2 by 1', 0.06), /Unknown/);
});
test('both original arms feed one common lift and the counter needs two ideal stages', () => {
  for (const [id, before, after] of [
    ['direct-loop', 6, 1],
    ['direct-counter', 13, 2],
  ]) {
    const lesson = lessons.find((l) => l.id === id);
    for (const input of lesson.inputs) {
      const n = describe(newRun(lesson, input)),
        q = planChapter(n, id);
      assert.equal(q.before, before);
      assert.equal(q.planned, after);
      assert.equal(q.after.kept.get('A').initialState().value, input[0] & 1);
      for (const w of q.node.wires) {
        const route = q.after.routes.find(
          (r) => r.from === w.from || r.path.includes(w.from.split('.')[0]),
        );
        assert(route, 'dead wire ' + w.from);
      }
      if (after === 1) {
        assert.throws(() => checkLoop(q, optimizedLoop({bit: 1 - input[0]}), 0.06), /mismatch/);
        assert.throws(() => checkLoop(q, optimizedLoop({bit: input[0], cut: true}), 0.06));
      }
    }
  }
});
