import assert from 'node:assert/strict';
import {compose, leaf} from '../../../../src/assembly.js';
import {lessons, newRun} from './model.mjs';
import {describe} from './library/index.mjs';
import {optimizedLoop} from './library/optimize.mjs';
import {checkPlacement, VTechBuilder, physicalPlan} from './library/physical-plan.mjs';
import {passage} from './m08/board.mjs';
import {createLoop} from './loop/index.mjs';
import {createSimple, simpleExperiment} from './loop/simple.mjs';

let sessions = 0,
  cuts = 0;
for (const lesson of lessons.filter((l) => l.direct)) {
  for (const input of lesson.inputs) {
    const run = newRun(lesson, input);
    const node = describe(run);
    const builder = new VTechBuilder(node);
    const exp = run.net.assembly;
    if (!exp) {
      const {missing} = builder.plan;
      assert(missing.some((text) => text.includes('no placed part')));
      assert.throws(() => builder.circuit(), /Incomplete physical placement/);
      continue;
    }
    const plan = builder.check(exp);
    assert.equal(plan, builder.plan);
    assert.deepEqual(plan.missing, []);
    for (const part of plan.parts) assert(exp.circuit.instances.includes(part));
    for (const link of exp.connections) {
      const connections = exp.connections.filter((edge) => edge !== link);
      assert.throws(() => checkPlacement(node, {...exp, connections}), /connection mismatch/);
      cuts++;
    }
    const bit = input[0],
      kind = lesson.direct;
    const session =
      kind === 'loop'
        ? await createLoop({bit, make: optimizedLoop})
        : kind === 'counter'
          ? await createLoop({bit, counter: true})
          : await passage(kind, bit);
    try {
      builder.check(session.exp);
      sessions++;
    } finally {
      session.dispose();
    }
  }
}

const bare = leaf({
  id: 'part',
  kind: 'guide',
  inputs: ['in'],
  outputs: ['out'],
  receive() {
    throw Error('unused');
  },
});
assert.match(physicalPlan(bare).missing[0], /part.*no placed part/);
// Independent semantic sessions share the placed Bit but never its retained state.
const rocker = describe(
  newRun(
    lessons.find((l) => l.id === 'direct-bit'),
    [0],
  ),
);
const missingSocket = leaf({
  id: 'unbound',
  kind: rocker.kind,
  placement: rocker.placement,
  frames: rocker.frames,
  inputs: ['unknown'],
  outputs: rocker.outputs,
  receive() {
    throw Error('unused');
  },
});
assert.match(physicalPlan(missingSocket).missing[0], /unbound.unknown.*socket/);
const bit = new VTechBuilder(
  compose({
    id: 'new-bit',
    kind: 'outer',
    inputs: ['enter'],
    outputs: ['zero', 'one'],
    children: [rocker],
    wires: [
      {from: 'new-bit.enter', to: rocker.id + '.in'},
      {from: rocker.id + '.left', to: 'new-bit.zero'},
      {from: rocker.id + '.right', to: 'new-bit.one'},
    ],
  }),
);
assert.deepEqual(bit.plan.inputs.enter, {component: rocker.placement.id, port: 'in'});
assert.deepEqual(bit.plan.outputs.zero, {component: rocker.placement.id, port: 'left'});
assert.deepEqual(bit.plan.outputs.one, {component: rocker.placement.id, port: 'right'});
const first = bit.semantic(),
  second = bit.semantic();
const B = {id: 'normal', material: 'B'},
  C = {id: 'control', material: 'C'};
assert.equal(first.step({enter: [B]}).outputs.one[0], B);
assert.equal(first.state.children[rocker.id].value, 1);
assert.equal(second.state.children[rocker.id].value, 0);
assert.equal(first.step({enter: [C]}).outputs.zero[0], C);
assert.throws(() => second.step({enter: [B]}, {cut: 'new-bit.enter'}), /Disconnected/);
assert.equal(bit.circuit().instances[0], rocker.placement);

const exp = simpleExperiment();
// Wrap every leaf in its own scope. Each link must resolve through the
// wrapper aliases in both directions without creating a second transport.
function wrap(child) {
  const id = 'group-' + child.id;
  return compose({
    id,
    kind: 'group',
    inputs: ['start'],
    outputs: ['finish'],
    children: [child],
    wires: [
      {from: id + '.start', to: child.id + '.' + child.inputs[0]},
      {from: child.id + '.' + child.outputs[0], to: id + '.finish'},
    ],
  });
}
function leaves(n) {
  return n.children.length ? n.children.flatMap(leaves) : [n];
}
const nested = compose({
  id: 'new-ring',
  kind: 'ring',
  inputs: [],
  outputs: [],
  children: leaves(describe(null, 'simple-loop', exp)).map((c) => wrap(wrap(wrap(c)))),
  wires: exp.circuit.connections.map(({from, to}) => ({
    from: 'group-group-group-' + from.component + '.finish',
    to: 'group-group-group-' + to.component + '.start',
  })),
});
for (const cut of [false, true]) {
  const session = await createSimple({cut});
  try {
    if (cut) {
      assert.throws(() => checkPlacement(nested, session.exp), /mismatch/);
      checkPlacement(session.exp.circuit.contract(), session.exp);
    } else {
      checkPlacement(nested, session.exp);
      const parts = session.exp.parts.slice().reverse();
      checkPlacement(nested, {...session.exp, parts});
      parts[0] = {...parts[0], ports: {...parts[0].ports, in: [999, 0, 0]}};
      assert.throws(() => checkPlacement(nested, {...session.exp, parts}), /socket mismatch/);
    }
    sessions++;
  } finally {
    session.dispose();
  }
}

const world = await new VTechBuilder(nested).physics({timestep: 1 / 960});
try {
  world.addMarble(exp.marble);
  let previous = world.snapshot(exp.marble.id);
  for (let i = 0; i < 20 * 960; i++) {
    world.step();
    const current = world.snapshot(exp.marble.id);
    assert.equal(exp.observe(previous, current), null);
    previous = current;
    if (current.laps === 1) break;
  }
  assert.equal(previous.laps, 1);
  console.log(
    `PASS ${sessions} bench sessions, ${cuts} missing connections rejected, one rebuilt Rapier lap in ${Math.round(previous.time * 960)} ticks`,
  );
} finally {
  world.dispose();
}
