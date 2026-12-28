import assert from 'node:assert/strict';
import test from 'node:test';
import {compose, leaf, startAt} from '../src/assembly.js';

const guide = (id) =>
  leaf({
    id,
    kind: 'guide',
    inputs: ['in'],
    outputs: ['out'],
    initial: 0,
    receive: ({value, token}) => ({value: value + 1, output: 'out', held: [], emitted: [token]}),
  });
const wire = (from, to) => ({from, to});
const B = {id: 'visitor', material: 'B'};
const C = {id: 'second', material: 'C'};

test('a run admits arrivals once and retains emissions from different rounds', () => {
  const board = compose({
    id: 'board',
    kind: 'two paths',
    inputs: ['a', 'b'],
    outputs: ['short', 'long'],
    children: ['left', 'right', 'last'].map(guide),
    wires: [
      wire('board.a', 'left.in'),
      wire('board.b', 'right.in'),
      wire('left.out', 'board.short'),
      wire('right.out', 'last.in'),
      wire('last.out', 'board.long'),
    ],
  });
  const run = board.session();
  const result = run.run({a: [B], b: [C]});
  assert.equal(result.rounds, 2);
  assert.equal(result.outputs.short[0], B);
  assert.equal(result.outputs.long[0], C);
  assert.deepEqual(
    result.events.map((e) => e.id),
    ['left', 'right', 'last'],
  );
  assert.equal(result.ready, true);
  assert.equal(run.run({b: [B]}).state.children.last.value, 2);
  assert.equal(board.session().state.children.last.value, 0);
  assert.throws(() => run.run({}, {limit: 0}), /positive round/);
});
test('a bound pauses a ring with exactly one marble still in flight', () => {
  const ring = compose({
    id: 'ring',
    kind: 'ring',
    inputs: [],
    outputs: [],
    children: [guide('x'), guide('y')],
    wires: [wire('x.out', 'y.in'), wire('y.out', 'x.in')],
  });
  const run = ring.session(startAt(ring, 'x.in', C));
  const first = run.run({}, {limit: 5});
  assert.equal(first.status, 'running');
  assert.equal(first.ready, false);
  assert.equal(first.state.pending['y.in'][0], C);
  assert.equal(first.state.children.x.value, 3);
  const next = run.step();
  assert.equal(next.state.children.y.value, 3);
  assert.equal(next.state.pending['x.in'][0], C);
  assert.throws(() => run.step({}, {cut: 'x.out'}), /Disconnected/);
  assert.equal(run.state, next.state);
});
