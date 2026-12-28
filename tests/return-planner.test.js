import {test} from 'node:test';
import assert from 'node:assert/strict';
import {planReturns, liftBound} from '../src/return-planner.js';
const at = (x, y) => [x, y, 0];
const head = (from, x, y) => ({id: from, from: [...from], at: at(x, y)});
const site = (id, ...heights) => ({
  id,
  sockets: heights.map((y, i) => ({id: 'port' + i, to: 'sink', at: at(i, y)})),
});
const problem = {
  returns: ['a', 'b', 'c'].map((from, i) => ({from, to: 'sink', at: at(i, i)})),
  placements: [site('split', 6, 7, 8), site('tall', 9, 7), site('short', 5, 6)],
  heads: [head('a', 0, 0), head('b', 1, 1), head('c', 2, 2), head('ab', 0, 0), head('abc', 0, 0)],
  exclusive: [{pair: ['a', 'b'], reason: 'different branches of one arrival'}],
  rise: 3,
  trim: 1,
  fit: ({head, socket}) => ({
    cost: Math.abs(head.at[0] - socket.at[0]),
    reservations: ['lane' + head.at[0]],
  }),
};
test('one joint choice of partition, placement, socket, lifts and residual drop', () => {
  const [best, ...others] = planReturns(problem);
  assert.equal(best.placement.id, 'short');
  assert.equal(best.lifts, 3);
  assert.deepEqual(
    best.routes.map((r) => [r.head.id, r.lifts, r.residual]),
    [
      ['c', 1, 0],
      ['ab', 2, 0],
    ],
  );
  assert(others.some((p) => p.placement.id === 'split' && p.lifts === 6));
  assert.equal(planReturns({...problem, exclusive: []})[0].lifts, 6);
});
test('reject a virtual shortcut, capacity conflict, uphill join and incompatible destination', () => {
  const placed = {...problem, placements: [site('one', 6)]};
  assert.deepEqual(planReturns(placed), []);
  assert.deepEqual(planReturns({...problem, fit: () => ({cost: 1, reservations: ['one lane']})}), []);
  assert.deepEqual(planReturns({...problem, fit: () => null}), []);
  assert.deepEqual(planReturns({...problem, heads: [head('ab', 0, 1), head('c', 2, 2)]}), []);
  assert.throws(() => planReturns({...problem, heads: [head('az', 0, 0)]}), /Unknown/);
  assert.throws(
    () => planReturns({...problem, exclusive: [{pair: ['a', 'b', 'c'], reason: 'unsafe'}]}),
    /pair/,
  );
  const returns = problem.returns.map((r) => (r.from === 'b' ? {...r, to: 'different'} : r));
  assert.deepEqual(planReturns({...problem, returns}), []);
  assert.throws(() => planReturns({...problem, heads: [head('a', 0, NaN)]}), /Unknown/);
  assert.throws(() => planReturns({...problem, rise: 0}), /Invalid/);
});
test('the launch assignment must cover every outlet once and be physically placeable', () => {
  const best = planReturns({
    ...problem,
    fit: ({head, socket}) => (head.id === 'c' && socket.id === 'port0' ? null : {cost: 1}),
  })[0];
  assert.notEqual(best.placement.id, 'short');
  assert.equal(
    planReturns({
      ...problem,
      placements: [site('overlap', 6, 6)],
      heads: [head('ab', 0, 0), head('b', 1, 1)],
    }).length,
    0,
  );
});
test('concurrent bank lower bound uses compatible sockets and grants free passive travel', () => {
  const evidence = liftBound(problem, ['a', 'c']);
  assert.deepEqual(
    evidence.map((r) => r.lifts),
    [2, 1],
  );
  assert.equal(
    planReturns(problem)[0].lifts,
    evidence.reduce((n, r) => n + r.lifts, 0),
  );
  assert.throws(() => liftBound(problem, ['a', 'a']), /simultaneous/);
  assert.throws(() => liftBound({...problem, placements: []}, ['c']), /socket/);
});
