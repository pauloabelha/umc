import assert from 'node:assert/strict';
import test from 'node:test';
import {Component} from '../src/component.js';
import {parallel, series} from '../src/wiring.js';
import {bindAssembly} from '../src/mechanics/contract.js';

const ports = {inputs: ['in'], outputs: ['out'], inputTypes: {in: ['C']}, outputTypes: {out: ['C']}};
const sealed = Component.compose({
  id: 'cell', ...ports,
  build() { assert.fail('The provider owns this entire occurrence'); },
});
const marble = {material: 'C', position: [0, 0, 0], velocity: [1, 0, 0], spin: [0, 0, 0]};
const arrival = (port, time = 0) => ({port, time, marble});

// Synthetic service times. An emission can precede readiness for another visit.
const service = (...times) => ({
  initialState: () => ({visits: 0}),
  transition: (s, e) => times.map(delay => ({
    state: {visits: s.visits + 1},
    outputs: [{port: 'out', time: e.time + delay, marble: e.marble}],
    readyAt: e.time + delay + 2,
  })),
});

test('a root profile is opaque even when reused as a bottom-up binding', () => {
  const called = [];
  const cell = sealed.timed({
    profile(node, path) {
      assert.equal(node, sealed);
      assert(Object.isFrozen(path));
      called.push(path);
      return service(1);
    },
  });
  assert.deepEqual(called, [['cell']]);
  const initial = cell.initialState();
  assert.notEqual(initial.state.cell, cell.initialState().state.cell);
  const [first] = cell.run(initial, [arrival('in')]);
  assert.deepEqual(first.outputs, [arrival('out', 1)]);
  assert.equal(first.readyAt.cell, 3);
  assert.equal(cell.run(first, [arrival('in', 2)])[0].status, 'unsupported-overlap');
  assert.equal(cell.run(first, [arrival('in', 3)])[0].state.cell.visits, 2);
  assert.equal(initial.state.cell.visits, 0);
  assert.throws(() => cell.run(initial, [arrival('other')]), /Unbound physical inlet/);
  assert.throws(() => cell.run(initial, [
    {port: 'in', time: 0, marble: {...marble, material: 'B'}},
  ]), /Unsupported material/);

  const wrapper = parallel('wrapper', sealed);
  const bound = bindAssembly(wrapper, new Map([[sealed.id, cell]]), assert.fail);
  const start = {state: {cell: initial}, readyAt: {cell: 0}};
  const [result] = bound.run(start, [arrival('cell/in')]);
  assert.deepEqual(result.outputs, [arrival('cell/out', 1)]);
  assert.equal(result.readyTime, 3);
  assert.equal(called.length, 1);
});

test('profiles are resolved once per visible occurrence and only real links incur delay', () => {
  const line = series('line', parallel('left', sealed), parallel('right', sealed));
  const visited = [], handoffs = [];
  const binding = line.timed({
    profile(node, path) {
      visited.push(path.join('/'));
      if (node === sealed) return path[1] === 'left' ? service(1, 2) : service(3);
    },
    handoff(wire, path) {
      handoffs.push([wire.from, wire.to, path]);
      return e => ({...e, time: e.time + 1});
    },
  }, {maxEvents: 1});
  assert.deepEqual(visited, ['line', 'line/left', 'line/left/cell', 'line/right', 'line/right/cell']);
  assert.deepEqual(handoffs, [['left.cell/out', 'right.cell/in', ['line']]]);
  const initial = binding.initialState();
  assert.notEqual(initial.state.left.state.cell, initial.state.right.state.cell);
  const branches = binding.run(initial, [arrival('left/cell/in')]);
  assert.equal(branches.length, 2);
  const results = branches.map(branch => {
    assert.equal(branch.status, 'running');
    assert.equal(branch.state.left.state.cell.visits, 1);
    assert.equal(branch.state.right.state.cell.visits, 0);
    const [done] = binding.run(branch);
    assert.equal(done.status, 'ready');
    assert.equal(done.readyAt.right, done.readyTime);
    assert.equal(done.readyAt.left, done.readyTime - 4);
    assert.deepEqual(done.outputs, [arrival('right/cell/out', done.readyTime - 2)]);
    return done.readyTime;
  });
  assert.deepEqual(results.sort(), [7, 8]);
});

test('undefined delegates to the leaf provider while invalid profiles fail at their occurrence', () => {
  const part = Component.leaf({id: 'part', ...ports, receive: assert.fail});
  const pair = parallel('pair', sealed, part);
  const model = {
    profile: node => node === sealed ? service(1) : undefined,
    leaf(node, path) {
      assert.equal(node, part);
      assert.deepEqual(path, ['pair', 'part']);
      return service(2);
    },
  };
  const binding = pair.timed(model);
  const [done] = binding.run(binding.initialState(), [arrival('part/in'), arrival('cell/in')]);
  assert.deepEqual(done.outputs, [arrival('cell/out', 1), arrival('part/out', 2)]);
  assert.throws(() => pair.timed({...model, profile: node => node === sealed ? {} : undefined}),
    /Missing mechanical profile: pair\/cell/);
});

test('the declaration may supply its own whole-component relation and delegate the rest', () => {
  const cpu = Component.compose({
    id: 'cpu', ...ports,
    transfer: () => service(3),
    build() { assert.fail('No internal wiring is needed to use the transfer'); },
  });
  assert.equal(cpu.describe().capabilities.transfer, true);
  const rack = parallel('rack', cpu, sealed);
  const model = rack.timed({profile: node => node === sealed ? service(1) : undefined});
  const [result] = model.run(model.initialState(), rack.inputs.map(port => arrival(port)));
  assert.equal(result.status, 'ready');
  assert.deepEqual(result.outputs.map(({port, time}) => [port, time]), [['cell/out', 1], ['cpu/out', 3]]);
  assert.equal(result.readyTime, 5);
  assert.throws(() => Component.leaf({id: 'bad', ...ports, transfer: 1, receive() {}}), /Invalid transfer/);
});
