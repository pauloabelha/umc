import assert from 'node:assert/strict';
import {Component} from '../../../../src/component.js';
import {arrivalFields} from './controls.mjs';
import {rfBit} from './library/rf-bit.mjs';
import {rfState, rfRows, rfExchange, rfLessons} from './rf-model.mjs';
import {describe} from './library/index.mjs';
import {roomNode} from './library/room.mjs';
import {compactCases, transitionCases, transitionRows} from './library/table.mjs';

// An unrecognized counter owns its initial value, even when that value is 0.
const counter = (initial) =>
  Component.leaf({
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
const box = Component.compose({
  id: 'box',
  inputs: ['start'],
  outputs: ['end'],
  children: [
    counter(7),
    Component.leaf({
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
  Component.leaf({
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

// Label changes cannot grant or revoke the compact material-independent display.
const cells = node => compactCases(Component.describe(node), transitionCases(node, 'protocol'))
  .map(row => row.cells);
const declared = toggle('foreign', 'Unregistered', {binary: true, materialIndependent: true});
assert.deepEqual(cells(declared), [['go: M', '0', '1', 'done: M'], ['go: M', '1', '0', 'done: M']]);
assert.equal(cells(renamed).length, 4);
assert.equal(cells(Component.leaf({
  id: 'fork', inputs: ['in'], outputs: ['B', 'C'], probe: {materialIndependent: true},
  receive: ({token}) => ({output: token.material, emitted: [token], held: [], value: null}),
})).length, 2);

// Inspecting a private RF instance uses its own qualified IDs and resident state.
const nested = rfBit(1, 0, 'private');
const live = nested.session();
assert.deepEqual(rfState(nested, live.state), {
  poses: '10', value: '1', children: {'private/X': '1', 'private/Y': '0'},
});
assert.deepEqual(arrivalFields(nested, {inlet: 'FLIP'}).map(f => f.value), ['', 'C']);
for (const spec of rfLessons) {
  const rows = spec.rows;
  assert.equal(rows.length, 4);
  assert.deepEqual(rows, rfRows(spec));
  assert.equal(rows, spec.rows);
  assert(Object.isFrozen(rows) && rows.every(Object.isFrozen));
}
assert.deepEqual(rfExchange(rfLessons[0]).map(({exits}) => exits), [
  ['R0', 'Done', 'R1'], ['Done', 'R1', 'R1'],
]);
assert.equal(rfState(nested, live.state).poses, '10');
console.log('Reflected controls, observed polymorphism and nested RF readouts PASS');
