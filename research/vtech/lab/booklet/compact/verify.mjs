import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {gunzipSync} from 'node:zlib';
import {lessons, newRun} from '../model.mjs';
import {ordinaryWires} from '../loop/assembly.mjs';
import {Triangle} from 'three';
import {clearance, triangles} from '../loop/clearance.mjs';
import {createLoop} from '../loop/index.mjs';
import {makeCompact} from './assembly.mjs';
import {trial} from './trial.mjs';

const assembly = makeCompact(),
  {supports, bodies, connections, circuit, floor} = assembly;
const active = circuit.instances.filter((i) => Object.keys(i.component.ports).length);
assert.equal(active.length, 13);
assert.equal(connections.length, 14);
assert.equal(bodies.filter((b) => b.motion === 'kinematic').length, 1);
assert.equal(bodies.filter((b) => b.motion === 'dynamic').length, 1);
assert.deepEqual(circuit.elevationIssues, []);
assert.deepEqual(clearance(assembly), []);
assert.deepEqual(clearance(makeCompact({bit: 1})), []);
assert.equal(clearance(makeCompact({wheel: {trim: false}})).length, 2);

// Check the physical manifest against the pillar plan, including its bottom
// datum. Fixed colliders alone cannot demonstrate load bearing or stability.
function checkMounts(solids) {
  const cells = new Set();
  for (const {
    id,
    cell: [x, h, z],
    kind,
  } of supports) {
    const b = solids.find((b) => b.owner === id);
    assert.ok(b, 'Missing support ' + id);
    assert.equal(circuit.instances.find((i) => i.id === id).component.evidence.dimensions.partId, kind);
    assert.deepEqual(b.shape, {kind: 'box', size: [0.06, 0.06, 0.06]});
    assert.deepEqual(b.position, [x * 0.06, floor + (h + 0.5) * 0.06, z * 0.06]);
    if (h) assert.ok(cells.has([x, h - 1, z].join(',')));
    cells.add([x, h, z].join(','));
  }
  assert.equal(cells.size, 38);
}
checkMounts(bodies);
for (const {id} of supports)
  assert.throws(() => checkMounts(bodies.filter((b) => b.owner !== id)), /Missing support/);
assert.equal(bodies.filter((b) => b.owner.startsWith('seat-')).length, 8);

// AABB overlap alone is insufficient for a curved rail or a shallow
// bowl. Require actual triangles touching both faces of each mounting.
const meshes = bodies.map(triangles);
const mounted = new Set();
for (const mount of meshes.filter((m) => /^(support|seat)-/.test(m.owner))) {
  for (const side of ['min', 'max']) {
    const plane = mount.bounds.clone();
    const y = plane[side].y;
    if (side === 'min' && Math.abs(y - floor) < 1e-8) continue;
    plane.max.y = plane.min.y = y;
    plane.expandByScalar(1e-8);
    const contacts = meshes.filter(
      (m) =>
        m !== mount &&
        m.motion === 'fixed' &&
        m.bounds.intersectsBox(plane) &&
        (side === 'min' ? m.bounds.min.y < y : m.bounds.max.y > y) &&
        m.faces.some(({f}) => plane.intersectsTriangle(new Triangle(...f))),
    );
    assert.ok(contacts.length, mount.id + ' ' + side + ' has no contact');
    if (side === 'max') for (const m of contacts) mounted.add(m.owner);
  }
}
for (const {id} of active) assert.ok(mounted.has(id), 'Unmounted ' + id);

// A centered stack under the short final straight would pierce A.
const underReturn = new Set(supports.filter((s) => s.parts.includes('return')).map((s) => s.id));
const shifted = bodies.map((b) =>
  underReturn.has(b.owner) ? {...b, position: [b.position[0], b.position[1], 0]} : b,
);
assert.ok(
  clearance({...assembly, bodies: shifted}).some(
    (hit) => hit.a === 'A/rail1' && underReturn.has(hit.b.split('/')[0]),
  ),
);

for (const {from} of connections) {
  const disconnect = from.component + '.' + from.port;
  const s = await createLoop({
    mode: 'semantic',
    make: makeCompact,
    disconnect,
    bit: from.port === 'left' ? 1 : 0,
  });
  const r = s.step(15);
  assert.equal(r.laps, 0);
  assert.equal(r.reason, 'Disconnected ' + disconnect);
  assert.throws(() => ordinaryWires(s.exp.circuit), /No returning route/);
  s.dispose();
}

const bits = [0, 1],
  masses = [0.002, 0.004];
const grid = [0.015, 0.018, 0.021].flatMap((width) =>
  [0.03, 0.04, 0.05].flatMap((wall) => bits.map((bit) => ({width, wall, bit, laps: 2}))),
);
const variants = [
  {delay: 0.27, hz: 900, trackFriction: 0.13, friction: 0.1, x: 0.025, z: -0.025},
  {delay: 0.68, hz: 1080, trackFriction: 0.25, friction: 0.22, x: -0.025, z: 0.025},
];
const pairs = bits.flatMap((bit) => masses.map((mass) => ({bit, mass})));
const validation = [
  ...pairs.map((pair) => ({...pair, laps: 8})),
  ...pairs.flatMap((pair) => variants.map((v) => ({...pair, laps: 4, ...v}))),
];
const cuts = [...active.slice(1), active[0]]
  .map(({id}) => ({cut: id, laps: 1}))
  .concat(bits.map((bit) => ({wall: 0, laps: 1, bit})));
const rows = gunzipSync(readFileSync(new URL('./receipts.jsonl.gz', import.meta.url)))
  .toString()
  .trim()
  .split('\n')
  .map(JSON.parse);
assert.deepEqual(
  rows.map((r) => r.options),
  [...grid, ...validation, ...cuts],
);

// The contract operates the actual connected leaves. UMC sees one switch,
// with all stateless, one-exit runs contracted. Physics must agree at both
// levels, including the material and identity seen by the semantic leaves.
function checkRest({ready, angle, spin, bit}) {
  assert.ok(ready && Math.abs(Math.abs(angle) - 0.4) < 0.03 && Math.abs(spin) < 0.15);
  assert.equal(Number(angle < 0), bit);
}
function checkTrace(row) {
  const {mass = 0.002, bit, laps, hz = 960} = row.options;
  assert.equal(row.status, 'running');
  assert.equal(row.completed, laps);
  const source = newRun(
    lessons.find((l) => l.id === 'direct-loop'),
    [bit],
  );
  const {circuit} = makeCompact(row.options);
  assert.deepEqual(ordinaryWires(circuit), Array.from(source.u.wire));
  const graph = circuit.contract({id: 'loop', entries: {drop: 'funnel.drop'}, exits: {}});
  const token = Object.freeze({id: 'same', material: mass === 0.004 ? 'C' : 'B'});
  let state = graph.initialState(),
    pose = bit,
    tick = 0,
    lastLap = 0,
    count = 0;
  for (const [i, event] of row.events.entries()) {
    const step = graph.step(i ? {} : {drop: [token]}, state);
    state = step.state;
    assert.equal(step.events.length, 1);
    const [e] = step.events;
    assert.equal(e.id, event.component);
    assert.equal(e.output, event.output);
    assert.equal(e.token, token);
    assert.ok(event.tick > tick && event.tick - lastLap <= 30 * hz);
    tick = event.tick;
    if (e.id === 'A') {
      const {crossing} = source.step();
      assert.equal(e.output, crossing.out ? 'right' : 'left');
      assert.equal(e.after.value, source.net.poses[0]);
      pose = e.after.value;
      checkRest(event);
    }
    assert.equal(event.bit, pose);
    if (e.id === 'funnel') {
      const entry = event.entry;
      checkRest(entry);
      assert.ok(entry.bit === pose && entry.tick < tick);
    }
    assert.equal(event.lap, i > 0 && e.id === 'funnel');
    if (event.lap) {
      lastLap = tick;
      count++;
      assert.equal(source.observed.data, pose);
      assert.equal(source.net.cursor, 0);
    }
  }
  assert.equal(count, laps);
  assert.equal(source.laps, laps);
  assert.equal(row.bit, pose);
}

let replays = 0;
for (const [i, row] of rows.entries()) {
  if (i < grid.length + validation.length) checkTrace(row);
  else {
    assert.equal(row.status, 'failed');
    assert.equal(row.completed, 0);
    assert.equal(
      row.reason,
      ['return', 'funnel'].includes(row.options.cut) ? 'Lap timeout' : 'Marble escaped',
    );
  }
  const nominal = row.options.width === 0.018 && row.options.wall === 0.04;
  if (process.argv.includes('--replay') || (nominal && !process.argv.includes('--quick'))) {
    // The archived search predates the inlet relief. Replay its original
    // hardware exactly, and check the installed wheel on the nominal pair.
    const options = {...row.options, wheel: {clearance: null}};
    assert.deepEqual(await trial(options), {...row, options});
    if (nominal) checkTrace(await trial(row.options));
    replays++;
  }
}
console.log('single wheel', {
  gridLaps: 2 * grid.length,
  validationLaps: validation.reduce((n, v) => n + v.laps, 0),
  semanticCuts: connections.length,
  physicalRemovals: cuts.length,
  supportChecks: supports.length,
  replays,
});
