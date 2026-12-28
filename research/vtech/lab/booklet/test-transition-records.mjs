import assert from 'node:assert/strict';
import {compose, leaf} from '../../../../src/assembly.js';
import {describe} from './library/index.mjs';
import {roomNode} from './library/room.mjs';
import {transitionCases, transitionRows} from './library/table.mjs';

// An unrecognized counter owns its initial value, even when that value is 0.
const counter = (initial) =>
  leaf({
    id: 'count',
    inputs: ['add'],
    outputs: ['out'],
    initial,
    receive({token, value}) {
      return {output: 'out', emitted: [token], held: [], value: value + 2};
    },
  });
for (const initial of [0, 7]) {
  const rows = transitionCases(counter(initial));
  assert.equal(rows.length, 2);
  for (const row of rows) {
    assert.equal(row.before, String(initial));
    assert.equal(row.after, String(initial + 2));
    assert.equal(row.status, 'pass');
    assert.equal(row.exits[0].token, row.arrivals[0].token);
  }
}
const box = compose({
  id: 'box',
  inputs: ['start'],
  outputs: ['end'],
  children: [
    counter(7),
    leaf({
      id: 'log',
      inputs: ['in'],
      outputs: ['out'],
      initial: {last: null},
      receive({token}) {
        return {output: 'out', emitted: [token], held: [], value: {last: token.material}};
      },
    }),
  ],
  wires: [
    {from: 'box.start', to: 'count.add'},
    {from: 'count.out', to: 'log.in'},
    {from: 'log.out', to: 'box.end'},
  ],
});
assert.deepEqual(
  transitionCases(box).map((row) => row.after),
  ['count = 9, log = {"last":"B"}', 'count = 9, log = {"last":"C"}'],
);
assert.equal(transitionCases(box, 'idle')[0].status, 'ready');

const barrel = describe(null, 'barrel');
const [waiting, , rejected, released] = transitionCases(barrel);
assert.equal(waiting.status, 'waiting');
assert.equal(released.status, 'pass');
assert.equal(rejected.status, null);
assert.equal(rejected.failure.round, 1);
assert.match(rejected.failure.message, /mixed pair/);
assert.deepEqual(transitionRows(barrel)[0], ['empty', 'in · B', 'held', 'B', 1]);

const room = roomNode('direct-shared', 0);
const partial = transitionCases(room, 'together').find((row) => row.error && row.exits.length);
const partialRequest = Object.fromEntries(partial.arrivals.map((a) => [a.port, [a.token]]));
assert.throws(
  () => room.session().run(partialRequest),
  (error) => {
    assert.equal(error.completed.rounds, partial.rounds);
    assert.equal(error.completed.outputs.Lexit[0], partial.exits[0].token);
    return /mixed pair/.test(error.message);
  },
);
assert.equal(partial.status, 'running');
assert.equal(partial.error, 'Mixed pair required');
assert.equal(partial.failure.round, partial.rounds + 1);
assert.equal(partial.exits[0].port, 'Lexit');
assert.equal(partial.exits[0].token, partial.arrivals[1].token);
assert(!Object.hasOwn(JSON.parse(JSON.stringify(partial)), 'failure'));

// Both visitors are B. Their IDs, not the order of the outlet collections,
// tell us which one took each branch in the two possible schedules.
const rocker = room.children.find((node) => node.id === 'D');
const [unordered, first, second] = transitionCases(rocker, 'together');
assert.equal(unordered.error, 'Order required');
assert.equal(unordered.status, null);
assert.notDeepEqual(first.schedule, second.schedule);
for (const row of [first, second]) {
  const tokenAt = (port) => row.exits.find((exit) => exit.port === port).token.id;
  assert.deepEqual([tokenAt('right'), tokenAt('left')], row.schedule);
}
console.log('Transition records · retained state, status, partial exits and token identity PASS');

// Labels and lesson IDs are presentation. Only the declared observation
// domain can turn a retained value into a table of both binary poses.
const toggle = (id, kind, probe) =>
  leaf({
    id,
    kind,
    probe,
    inputs: ['go'],
    outputs: ['done'],
    initial: 0,
    receive: ({token, value}) => ({value: 1 - value, held: [], emitted: [token], output: 'done'}),
  });
const renamed = toggle('foreign', 'Unregistered', {binary: true});
assert.deepEqual(
  transitionRows(renamed).map((r) => r[3]),
  ['1', '1', '0', '0'],
);
assert.equal(transitionRows(toggle('direct-shared', 'M-08 Bit')).length, 2);
assert.deepEqual(
  transitionRows(toggle('one', 'X', {binary: true, request: 'C'})).map((r) => r[1]),
  ['go · C', 'go · C'],
);
