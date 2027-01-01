import test from 'node:test';
import assert from 'node:assert/strict';
import {Component} from '../src/component.js';
import {parallel} from '../src/wiring.js';

const guide = (id, options = {}) => Component.leaf({
  id, inputs: ['in'], outputs: ['out'],
  receive: ({token, value, held}) => ({output: 'out', emitted: [token], value, held}),
  ...options,
});

test('taking a prefix advances only the requested contacts and propagates late errors', () => {
  let calls = 0;
  const leaf = guide('sensor', {
    receive({token}) {
      calls++;
      if (token.material === 'C') throw Error('broken contact');
      return {output: 'out', held: [], emitted: [token]};
    },
  });
  const rows = leaf.transitionRows();
  assert.equal(calls, 0);
  const first = rows.next().value;
  assert.equal(calls, 1);
  assert.equal(first.arrivals[0].token, first.exits[0].token);
  assert.throws(() => rows.next(), /broken contact/);
  assert.throws(() => leaf.transitionTable(), /broken contact/);
  const prefix = leaf.transitionRows();
  prefix.next();
  prefix.return();
  assert(prefix.next().done);
  assert.equal(calls, 5);
});

test('a 64-bit register exposes exact binary prefixes without collecting all states', () => {
  const width = 64;
  const register = parallel('register', ...Array.from({length: width}, (_, i) =>
    guide('bit' + i, {probe: {binary: true}, initial: 1})));
  const rows = register.transitionRows('idle');
  for (let i = 0; i < 5; i++) {
    const {before, after} = rows.next().value;
    assert.equal(before, i.toString(2).padStart(width, '0'));
    assert.equal(after, before);
  }
  rows.return();
  assert.throws(() => register.transitionTable('idle'), /Too many states/);
  assert.equal(register.semantic().state.children.bit0.value, 1);
});

test('wide simultaneous inputs preserve typed request order and avoid retained identities', () => {
  const inputs = Array.from({length: 128}, (_, i) => 'p' + i);
  const node = guide('junction', {
    inputs, inputTypes: {p125: ['C'], p126: ['B']}, commutes: true,
    held: [{id: 'visitor0', material: 'B'}],
  });
  const stream = node.transitionRows('together');
  for (const expected of [
    ['p126.B', 'p127.B'], ['p126.B', 'p127.C'],
    ['p125.C', 'p127.B'], ['p125.C', 'p127.C'], ['p125.C', 'p126.B'],
    ['p125.C', 'p126.B', 'p127.B'],
  ]) {
    const {arrivals, exits} = stream.next().value;
    assert.deepEqual(arrivals.map(a => a.port + '.' + a.token.material), expected);
    for (const [i, {token}] of arrivals.entries()) {
      assert.equal(token.id, 'visitor' + (i + 1));
      assert.equal(token, exits[i].token);
    }
  }
  stream.return();
});

test('unscheduled probes and both contact orders remain separate observations', () => {
  const node = guide('junction', {inputTypes: {in: ['C']}});
  const rows = node.transitionRows('together');
  const unscheduled = rows.next().value;
  assert.equal(unscheduled.error, 'Order required');
  unscheduled.arrivals[0].token.id = 'changed';
  for (const expected of [['visitor0', 'visitor1'], ['visitor1', 'visitor0']]) {
    const item = rows.next().value;
    assert.deepEqual(item.schedule, expected);
    assert.deepEqual(item.exits.map(e => e.token.id), expected);
  }
  assert(rows.next().done);
  assert.equal(node.transitionTable('together').length, 3);
});
