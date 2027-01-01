import assert from 'node:assert/strict';
import test from 'node:test';
import {Component} from '../src/component.js';
import {bindAssembly, compileMechanics, mechanicalComponent} from '../src/mechanics/contract.js';

const marble = material => ({material, position: [0, 0, 0], velocity: [1, 0, 0], spin: [0, 0, 0]});
const request = (time = 0) => ({time, port: 'in', marble: marble('C')});
const emit = (time, marble) => ({time, port: 'out', marble});
const sockets = {kind: 'synthetic', inputs: ['in'], outputs: ['out']};

function part(id, initial, transition) {
  const definition = Component.leaf({...sockets, id, receive: () => { throw Error('Timed fixture only'); }});
  return {id, definition, initial, binding: mechanicalComponent({definition, transition})};
}

// Each link advances time by one. Public aliases add no delay.
function chain(id, ...parts) {
  const children = parts.map(p => p.definition);
  const wires = [{from: id + '.in', to: parts[0].id + '.in'}];
  for (const [i, p] of parts.entries()) {
    const to = parts[i + 1] ? parts[i + 1].id + '.in' : id + '.out';
    wires.push({from: p.id + '.out', to});
  }
  const definition = Component.compose({...sockets, id, children, wires});
  const bindings = new Map(parts.map(p => [p.id, p.binding]));
  const binding = bindAssembly(definition, bindings, () => e => ({...e, time: e.time + 1}));
  const initial = {
    state: Object.fromEntries(parts.map(p => [p.id, p.initial])),
    readyAt: Object.fromEntries(parts.map(p => [p.id, 0])),
  };
  return {id, definition, initial, binding};
}

function track(id, durations, count = 0) {
  return part(id, count, (n, e) => durations.map(d => ({
    state: n + 1, readyAt: e.time + d, outputs: [emit(e.time + d, e.marble)],
  })));
}

test('a pipeline admits the next marble as soon as each visited leaf is free', () => {
  for (const a of [1, 2]) for (const b of [1, 2]) for (const gap of [0, 1, 2, 3, 4, 5]) {
    const L = part('L', marble('B'), (held, e) => [{
      state: null, readyAt: e.time + 1 + gap,
      outputs: [emit(e.time + 1, held), emit(e.time + 1 + gap, e.marble)],
    }]);
    const A = track('A', [a]), B = track('B', [b]);
    const layouts = [
      chain('flat', L, A, B),
      chain('left', chain('LA', L, A), B),
      chain('right', L, chain('AB', A, B)),
    ];
    for (const {id, initial, binding} of layouts) {
      const run = () => binding.step(initial, request());
      const label = JSON.stringify({id, a, b, gap});
      if (gap < Math.max(a, b)) {
        assert.throws(run, /unsupported-overlap/, label);
        continue;
      }
      const first = 3 + a + b;
      let outcomes;
      assert.doesNotThrow(() => { outcomes = run(); }, label);
      assert.equal(outcomes.length, 1, label);
      assert.equal(outcomes[0].readyAt, first + gap, label);
      assert.deepEqual(outcomes[0].outputs, [
        emit(first, marble('B')), emit(first + gap, marble('C')),
      ], label);
    }
  }
});

test('two nested instances may reuse a local name and retain independent state across calls', () => {
  const left = chain('left', track('track', [1, 2], 10));
  const right = chain('right', track('track', [3], 20));
  const {binding, initial} = chain('pair', left, right);
  const counts = p => [p.state.left.state.track, p.state.right.state.track];
  const times = rows => rows.map(r => r.outputs[0].time).sort((a, b) => a - b);
  const first = binding.step(initial, request());
  assert.deepEqual(times(first), [5, 6]);
  for (const outcome of first) {
    const t = outcome.readyAt;
    const next = binding.step(outcome.state, request(t));
    assert.deepEqual(times(next), [t + 5, t + 6]);
    for (const n of next) assert.deepEqual(counts(n.state), [12, 22]);
    assert.deepEqual(counts(outcome.state), [11, 21]);
  }
  assert.deepEqual(counts(initial), [10, 20]);
});

test('a compiled child reused by a bottom-up parent preserves leaf readiness and internal delays', () => {
  const L = part('L', marble('B'), (held, e) => [{
    state: null, readyAt: e.time + 3, outputs: [emit(e.time + 1, held), emit(e.time + 3, e.marble)],
  }]);
  const ab = chain('AB', track('A', [1]), track('B', [1]));
  const binding = compileMechanics(ab.definition, {
    leaf: () => ({
      initialState: () => 0,
      transition: (n, e) => [{state: n + 1, readyAt: e.time + 1, outputs: [emit(e.time + 1, e.marble)]}],
    }),
    handoff: () => e => ({...e, time: e.time + 1}),
  });
  const board = chain('board', L, {...ab, binding, initial: binding.initialState()});
  const [result] = board.binding.run(board.initial, [request()]);
  assert.equal(result.status, 'ready');
  assert.deepEqual(result.outputs, [emit(5, marble('B')), emit(7, marble('C'))]);
  assert.deepEqual(result.state.AB.state, {A: 2, B: 2});
});
