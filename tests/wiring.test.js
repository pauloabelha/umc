import {test} from 'node:test';
import assert from 'node:assert/strict';
import {leaf, initialState, startAt, step} from '../src/assembly.js';
import {wire, parallel, series, feedback, interpret} from '../src/wiring.js';
import {heights} from '../src/height.js';
const rail = (id, dy = 0) =>
  leaf({
    id,
    kind: 'guide',
    inputs: ['in'],
    outputs: ['out'],
    heights: {in: 0, out: dy},
    receive: ({token}) => ({value: null, held: [], output: 'out', emitted: [token]}),
  });
const m = {id: 'test', material: 'C'};
test('series and feedback preserve identity and bounded progress through nested groups', () => {
  const route = series('route', rail('a'), rail('b'));
  const ring = feedback('ring', route, [['b/out', 'a/in']]);
  assert.deepEqual([ring.inputs, ring.outputs], [[], []]);
  let s = startAt(ring, 'a.in', m);
  for (let i = 0; i < 10; i++) {
    const r = step(ring, {}, s);
    assert.deepEqual(
      r.events.map((e) => e.id),
      [i % 2 ? 'b' : 'a'],
    );
    assert.equal(r.events[0].token, m);
    s = r.state;
  }
  assert.equal(interpret(ring, {leaf: () => 1, assembly: (_, n) => n.reduce((a, b) => a + b)}), 2);
});
test('parallel preserves exposed mouths, partial joins are explicit, full joins require matching arity', () => {
  const both = parallel('both', rail('x'), rail('y'));
  assert.deepEqual(both.inputs, ['x/in', 'y/in']);
  assert.throws(() => series('bad', both, rail('z')), /bijection/);
  const c = wire('pair', [both, rail('z')], [{from: 'both.x/out', to: 'z.in'}]);
  let {state} = step(c, {'both/x/in': [m]}, initialState(c));
  assert.deepEqual(step(c, {}, state).outputs['z/out'], [m]);
});
test('an uphill deficit cannot vanish on a closed route, unknown heights stay open', () => {
  const edges = [
    {from: 'a.out', to: 'b.in'},
    {from: 'b.out', to: 'a.in'},
  ];
  assert.equal(heights([rail('a', -2), rail('b', 2)], edges).status, 'balanced');
  assert.equal(heights([rail('a', -2), rail('b', 3)], edges).status, 'inconsistent');
  assert.equal(heights([rail('a', -2), {...rail('b'), heights: {}}], edges).status, 'open');
});
