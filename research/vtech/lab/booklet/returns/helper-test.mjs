import assert from 'node:assert/strict';
import {makeH} from './helper-route.mjs';
import {mountRoute} from './lift.mjs';
import {installStack} from './stack.mjs';
import {initPhysics, DT} from '../../m56/physics.mjs';
import {buildBarrel, createWorld, admit} from '../shared-physics/components.mjs';
import {installBit} from '../shared-physics/bit.mjs';
import {barrelFeed} from '../m18/feed.mjs';
import {localPosition, metres, xyz} from '../shared-physics/sorter.mjs';
await initPhysics();

// This exercises the identical graph used to create the colliders. The
// public boundary has a socket at either end, in addition to each rail joint.
function semantics(route) {
  const node = route.circuit.contract({
    id: 'H-return',
    entries: {in: 'H-lead.in'},
    exits: {out: 'H-tail.out'},
  });
  const parts = route.parts.map((p) => p.id);
  const removals = Object.values(cases)
    .flat()
    .map((c) => c.cut)
    .filter(Boolean);
  assert.deepEqual(removals.slice().sort(), parts.slice().sort());
  for (const material of ['B', 'C']) {
    const token = {id: 'trial', material};
    function run(cut) {
      let state = node.initialState();
      for (const [i, id] of parts.entries()) {
        const r = node.step(i ? {} : {in: [token]}, state, {cut});
        assert.deepEqual(
          r.events.map((e) => e.id),
          [id],
        );
        assert.equal(r.ready, i === parts.length - 1);
        assert.deepEqual(r.outputs.out, r.ready ? [token] : []);
        state = r.state;
      }
    }
    run();
    for (const edge of node.wires) assert.throws(() => run(edge.id), /Disconnected output/);
  }
  return {parts: parts.length, cuts: node.wires.length, materials: ['B', 'C']};
}

function probe({
  lead = 0.3,
  first = 0.09,
  bend = 0.09,
  offset = 0,
  delay = 0,
  cut = null,
  logical = false,
  stack,
} = {}) {
  const world = createWorld();
  try {
    const b = buildBarrel(world);
    const m3 = barrelFeed({x: -0.004})(world, b);
    const base = metres(m3.neck);
    const [, m1, m2] = installStack(world, base, stack ?? {dx: 0.13, dy: 0.135});
    if (stack) assert(Math.abs(m1.origin[1] - base[1] - 2 * stack.dy + stack.lower) < 1e-9);
    const [x, y, z] = b.sorters[0].ports.helper,
      origin = metres([x - 0.9, y - 0.2 - 4.28 * 1.5, z]);
    const h = installBit(world, {id: 'H', bit: 0, origin});
    const from = h.ports.right,
      to = m1.entry(-1, 0, 0.155);
    to[1] -= 0.01;
    const route = makeH(from, to, {first, bend, lead});
    if (logical) return semantics(route);
    const motor = mountRoute(world, route, {delay, cut});
    const release = h.ports.entry.slice();
    release[0] += offset;
    const ball = admit(world, 'B', release);
    const wheels = route.parts.filter((p) => p.id.startsWith('H-lift')).map((p) => p.ports.out);
    const necks = [m1.origin, m2.origin, metres(m3.neck)];
    const lifts = [],
      merges = [];
    let prev = xyz(ball.body),
      exit = null,
      t = 0;
    for (let i = 1; i <= 93000; i++) {
      motor.advance(i * DT);
      world.step();
      t = i;
      const q = xyz(ball.body);
      if (
        !exit &&
        prev[2] < from[2] &&
        q[2] >= from[2] &&
        Math.abs(q[0] - from[0]) < 0.03 &&
        Math.abs(q[1] - from[1]) < 0.03
      )
        exit = t;
      const out = wheels[lifts.length];
      if (
        out &&
        prev[0] > out[0] &&
        q[0] <= out[0] &&
        Math.abs(q[2] - out[2]) <= 0.03 &&
        q[1] > out[1] - 0.003 &&
        q[1] < out[1] + 0.06
      )
        lifts.push(t);
      const neck = necks[merges.length];
      if (
        neck &&
        prev[1] >= neck[1] &&
        q[1] < neck[1] &&
        Math.hypot(q[0] - neck[0], q[2] - neck[2]) < 0.023
      )
        merges.push(t);
      prev = q;
      if (q[1] < -0.2 || (merges.length === 3 && t >= merges[2] + 1920)) break;
    }
    const held = b.held(localPosition(ball.body));
    const ready =
      Math.abs(b.angle()) < 0.05 &&
      Math.abs(b.mover.angvel().z) < 0.15 &&
      Math.abs(Math.abs(h.angle()) - 0.4) < 0.03 &&
      Math.abs(h.rocker.angvel().z) < 0.15;
    const pass =
      !!exit &&
      h.pose() === 1 &&
      ready &&
      held &&
      lifts.length === 13 &&
      merges.length === 3 &&
      merges[2] + 1920 <= t;
    return {
      stack,
      lead,
      first,
      bend,
      offset,
      delay,
      cut,
      exit,
      lifts,
      merges,
      t,
      pose: h.pose(),
      ready,
      held,
      pass,
      q: xyz(ball.body),
    };
  } finally {
    world.free();
  }
}

const cases = {
  grid: [0.08, 0.09, 0.1].flatMap((first) => [0.085, 0.09, 0.095].map((bend) => ({first, bend}))),
  validation: [0.125, 0.375, 0.625, 0.875].map((delay, i) => ({
    delay,
    offset: i % 2 ? 0.0012 : -0.0012,
  })),
  cuts: ['H-lift1', 'H-lift7', 'H-lift13', 'H-back'].map((cut) => ({cut})),
  wheels: [2, 3, 4, 5, 6, 8, 9, 10, 11, 12].map((i) => ({cut: 'H-lift' + i})),
  seams: Array.from({length: 12}, (_, i) => ({cut: 'H-seam' + (i + 1)})),
  mounting: [0, -0.0012, 0.0012].map((offset) => ({
    offset,
    stack: {dx: 0.13, dy: 0.14, offset: -0.025, lower: 0.03},
  })),
  rails: ['lead', 'turn0', 'turn1', 'turn2', 'turn3', 'tail'].map((name) => ({cut: 'H-' + name})),
};
for (const key of process.argv.slice(2).length ? process.argv.slice(2) : Object.keys(cases)) {
  if (key === 'semantic') {
    console.log(JSON.stringify(probe({logical: true})));
    continue;
  }
  for (const trial of key === 'nominal' ? [{}] : cases[key]) {
    const record = probe(trial);
    console.log(JSON.stringify(record));
    if (record.pass === !!trial.cut) process.exitCode = 1;
  }
}
