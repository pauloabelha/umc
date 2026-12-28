import assert from 'node:assert/strict';
import {benchCatalog, makeExperiment} from '../../../../../src/simulator/catalog.js';
import {leaf, compose} from '../../../../../src/assembly.js';
import {describe, step, initialState, startAt} from './index.mjs';
import {lessons, newRun, programmed} from '../model.mjs';
import {LeafNet} from '../audit/leaf-net.mjs';
import {roomNode} from './room.mjs';

const ball = (material, id = material) => ({id, material}),
  B = ball('B'),
  C = ball('C');
const lesson = (id) => lessons.find((l) => l.id === id);
const board = (id, pose = 0) => describe(newRun(lesson('direct-' + id), [pose]));
const flatten = (node) => [node, ...node.children.flatMap(flatten)];
const stats = {leaves: 0, passes: 0, laps: 0, requests: 0, roomCuts: 0, innerCuts: 0, programs: 0};
function settle(node, state, arrivals, options) {
  const paths = [],
    events = [],
    exits = [];
  for (let round = 0; round < 512; round++) {
    const next = step(node, round ? {} : arrivals, state, options);
    state = next.state;
    paths.push(...next.paths);
    events.push(...next.events);
    for (const [port, tokens] of Object.entries(next.outputs))
      exits.push(...tokens.map((token) => ({port, token, round})));
    if (next.ready) return {paths, events, exits, state, round, status: next.status};
  }
  throw Error('Unsettled ' + node.id);
}

// Check the actual ten public lab fixtures, including the route-only counter.
for (const {id} of benchCatalog) {
  const {circuit} = makeExperiment({component: id});
  const contract = circuit.contract(),
    nodes = flatten(contract);
  assert.deepEqual(
    nodes
      .filter((n) => !n.children.length)
      .map((n) => n.id)
      .sort(),
    circuit.instances.map((i) => i.id).sort(),
  );
  for (const node of nodes)
    for (const [key, frame] of Object.entries(node.frames)) {
      assert(node.inputs.includes(key) || node.outputs.includes(key));
      assert.equal(frame.direction, node.inputs.includes(key) ? 'input' : 'output');
    }
  for (const node of nodes.filter((n) => !n.children.length))
    for (const port of node.inputs)
      for (const token of [B, C]) {
        const result = node.step({[port]: [token]});
        assert.deepEqual(Object.values(result.outputs).flat(), [token]);
        stats.passes++;
      }
}

const bit = board('bit');
assert(!bit.children.length);
assert.throws(() => step(bit, {in: [B, C]}), /schedule/);
const ordered = step(bit, {in: [B, C]}, undefined, {schedule: ['C', 'B']});
assert.deepEqual(ordered.outputs, {left: [B], right: [C]});
assert.equal(ordered.state.value, 0);
assert.throws(() => step(bit, {in: [B, B]}), /Duplicate marble/);
assert.throws(() => step(bit, {in: [ball('Z')]}), /material/);
assert.throws(() => step(bit, {right: [C]}), /collection/);
assert.throws(() => step(bit, {in: B}), /collection/);
const fake = leaf({
  id: 'fake',
  kind: 'fault',
  inputs: ['in'],
  outputs: ['out'],
  receive: () => ({output: 'out', held: [], emitted: [C]}),
});
assert.throws(() => step(fake, {in: [B]}), /identity/);
assert.throws(
  () =>
    compose({
      id: 'pair',
      kind: 'fault',
      inputs: ['x', 'y'],
      outputs: ['a', 'b'],
      children: [bit],
      wires: [
        {from: 'pair.x', to: 'A.in'},
        {from: 'pair.y', to: 'A.in'},
      ],
    }),
  /merge/,
);

for (const name of ['merge', 'magnetic', 'barrel']) {
  const node = describe(null, name);
  for (const child of node.children)
    for (const input of child.inputs)
      for (const token of [B, C]) {
        const result = step(child, {[input]: [token]});
        assert.deepEqual([...Object.values(result.outputs).flat(), ...result.state.held], [token]);
        stats.passes++;
      }
  if (name === 'barrel') {
    for (const [a, b] of [
      [B, C],
      [C, B],
    ]) {
      const pair = settle(node, undefined, {in: [a, b]});
      assert.deepEqual(
        pair.exits.map((e) => e.token),
        [a, b],
      );
      let state = initialState(node);
      for (let i = 0; i < 3; i++) {
        const first = settle(node, state, {in: [a]});
        assert.equal(first.status, 'waiting');
        assert(!first.exits.length);
        assert.deepEqual(first.state.children['B/tray'].held, [a]);
        assert.throws(() => step(node, {in: [a]}, first.state), /Duplicate marble/);
        assert.throws(() => step(node, {in: [ball(a.material, 'other')]}, first.state), /mixed pair/);
        const second = settle(node, first.state, {in: [b]});
        assert.deepEqual(
          second.exits.map((e) => e.token),
          [a, b],
        );
        assert.deepEqual(
          second.events.map((e) => e.id),
          ['B/tray', 'B/receiver', 'B/receiver'],
        );
        state = second.state;
      }
    }
  } else
    for (const input of node.inputs) {
      const result = settle(node, undefined, {[input]: [B, C]});
      assert.deepEqual(
        result.exits.map((e) => e.port),
        name === 'merge' ? ['out', 'out'] : ['helper', 'control'],
      );
    }
}

// Every shot uses the previous state. The public control exit and the
// return of the resident marble need not be the same round.
const covered = new Map(),
  interior = new Map();
for (const pose of [0, 1])
  for (const stage of [0, 1, 2]) {
    const node = roomNode('direct-shared', pose, stage);
    for (const [i, entry] of ['S', 'L'].entries()) {
      let state = initialState(node),
        value = pose;
      for (const port of [entry, 'L', 'L', 'S', 'S', 'L']) {
        const result = settle(node, state, {[port]: [C]});
        value = 1 - value;
        assert.deepEqual(
          result.exits.map((e) => [e.port, e.token]),
          [[port === 'S' ? String(value) : 'Lexit', C]],
        );
        const data = result.events.filter((e) => e.id === 'D');
        assert.equal(data.length, 1);
        assert.equal(data[0].token.material, port === 'S' ? 'C' : 'B');
        assert(
          result.paths.some(
            (p) => p.from === 'merge4.out' && p.to === 'D.in' && p.token === data[0].token,
          ),
        );
        assert.equal(result.state.children.D.value, value);
        assert.equal(result.state.children.H.value, 1);
        assert.equal(result.state.children.C.value, 1);
        assert.deepEqual(result.state.children.B.children['B/tray'].held, [
          ball('B', 'helper@direct-shared'),
        ]);
        if (port === 'L') assert(result.exits[0].round < result.round);
        if (!stage) for (const p of result.paths) covered.set(p.id, {node, state, port});
        state = result.state;
        stats.requests++;
      }
      if (stage) continue;
      const observed = [];
      const net = new LeafNet(Int32Array.of(-2, -2, -2), Uint8Array.of(1 - pose), i, {
        priority: 'helper',
        idle: 'hold',
        onLeaf: (e) => observed.push(e),
      });
      net.step();
      while (net.debt) net.idleOne(0);
      for (const event of observed) if (event.to) interior.set(event.from, {pose, i});
    }
  }
const room = board('shared');
const links = flatten(room).flatMap((n) => n.wires);
assert.equal(links.length, 63);
for (const {id} of links) {
  const {node, state, port} = covered.get(id);
  assert.throws(() => settle(node, state, {[port]: [C]}, {cut: id}), /Disconnected output/);
  stats.roomCuts++;
}
assert.equal(interior.size, 17);
for (const [from, {pose, i}] of interior) {
  const net = new LeafNet(Int32Array.of(-2, -2, -2), Uint8Array.of(1 - pose), i, {
    priority: 'helper',
    idle: 'hold',
    cutLeaf: from,
  });
  assert.throws(() => {
    net.step();
    while (net.debt) net.idleOne(0);
  }, /Disconnected device/);
  stats.innerCuts++;
}

for (const name of ['inc', 'dec', 'bit', 'loop', 'counter']) {
  const modulus = name === 'bit' || name === 'loop' ? 2 : 4;
  for (let initial = 0; initial < modulus; initial++) {
    const node = board(name, initial);
    for (const n of flatten(node).filter((n) => n.children.length === 0)) {
      stats.leaves++;
      for (const port of n.inputs)
        for (const token of [B, C]) {
          const result = step(n, {[port]: [token]});
          assert.deepEqual(Object.values(result.outputs).flat(), [token]);
          stats.passes++;
        }
    }
    let value = initial,
      state = initialState(node);
    const circulating = !node.outputs.length;
    for (let i = 0; i < 8; i++) {
      let exits = [],
        poses = {};
      for (let k = 0; k < 100; k++) {
        const next = step(node, !k && (!circulating || !i) ? {[node.inputs[0]]: [B]} : {}, state);
        state = next.state;
        for (const event of next.events)
          if (event.id === 'A' || event.id === 'B') poses[event.id] = event.after.value;
        exits.push(...Object.values(next.outputs).flat());
        if (circulating ? next.events.some((e) => e.id === 'funnel' && e.input !== 'drop') : next.ready)
          break;
      }
      const old = value;
      value = (value + (name === 'dec' ? 3 : 1)) % modulus;
      assert.deepEqual(exits, circulating ? [] : [B]);
      assert.equal(poses.A, value % 2);
      if (modulus === 4) assert.equal(poses.B ?? old >> 1, value >> 1);
      if (circulating) stats.laps++;
    }
  }
}
const simple = describe(null, 'simple-loop', makeExperiment({component: 'closed-loop'}));
let loop = startAt(simple, 'elevator.in', B);
for (let k = 0; k < 27; k++) {
  const next = step(simple, {}, loop);
  assert.equal(next.events.length, 1);
  assert.equal(next.events[0].token, B);
  if (next.events[0].id === 'elevator') stats.laps++;
  loop = next.state;
}

// Compare every register request against the independent UMC crossing
// checker. No switch or phase is restored by this harness.
for (const kind of ['decjz', 'fixed-counter', 'bidirectional']) {
  const l = lesson('direct-' + kind);
  for (const input of l.inputs) {
    const run = newRun(l, input),
      node = describe(run);
    let state = initialState(node);
    for (let i = 0; i < 6; i++) {
      const port =
        node.inputs.length === 1
          ? 'in'
          : i % 3 !== 2
            ? input[1]
            : node.inputs.find((n) => n !== input[1]);
      if (i) run.admit(port);
      while (!run.done) run.step();
      const result = settle(node, state, {[port]: [C]});
      assert.equal(result.exits.length, 1);
      assert.equal(result.exits[0].token, C);
      const outputs =
        kind === 'decjz'
          ? ['decremented', 'zero']
          : [
              'inc-done',
              'overflow',
              kind === 'fixed-counter' ? 'zero' : 'underflow',
              kind === 'fixed-counter' ? 'dec' : 'dec-done',
            ];
      assert.equal(result.exits[0].port, outputs[-2 - run.net.cursor]);
      state = result.state;
      for (const [j, q] of run.net.bits.entries())
        assert.equal(state.children['R' + j].children['R' + j + '/D'].value, 1 - q);
      stats.requests++;
    }
  }
}

for (const l of programmed) {
  const run = newRun(l, l.example),
    node = describe(run);
  assert.equal(node.children.filter((n) => n.kind === 'Shared bit').length, run.n.initial.length);
  if (l.id !== 'bit' && !process.argv.includes('--programs')) continue;
  let state = initialState(node),
    exits = [],
    rounds = 0;
  do {
    const result = step(node, rounds ? {} : {in: [C]}, state);
    state = result.state;
    exits.push(...result.outputs.halt);
    assert(!result.outputs.fault.length);
    assert(++rounds < 1000000);
    if (result.ready) break;
  } while (true);
  assert.deepEqual(exits, [C]);
  while (!run.done) run.step();
  for (const [j, q] of run.net.bits.entries()) {
    const actual = state.children['R' + j]?.children['R' + j + '/D'].value ?? 1 - run.n.initial[j];
    assert.equal(actual, 1 - q, l.id + ' R' + j);
  }
  console.log(l.id, rounds, 'rounds', run.net.calls, 'crossings');
  stats.programs++;
}
console.log(stats);
