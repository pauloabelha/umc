import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {gunzipSync} from 'node:zlib';
import {createRoomSemantics} from '../shared-physics/semantic.mjs';
import {buildDisplay} from '../part-view.mjs';
import {createCompactRoom} from './index.mjs';
import {screen} from './screen.mjs';
import {cases, run} from './pilot.mjs';

const file = new URL('./physics.jsonl.gz', import.meta.url);
const records = gunzipSync(readFileSync(file))
  .toString()
  .trim()
  .split('\n')
  .map((s) => JSON.parse(s));
assert.deepEqual(
  records.map((r) => r.opts),
  [...cases()],
);

// Project the leaf log to the planes independently observed by Rapier.
// Two marbles may exchange order, so compare crossings per marble.
function observed(events, material) {
  return events
    .filter(
      (e) =>
        e.material === material &&
        /^(merge\d\/bowl|B\/receiver|X\/strip|S[01]\/strip|[CDH])\./.test(e.port),
    )
    .map((e) => e.port.replace(/\/(bowl|receiver|strip)\./, '.'));
}
const totals = {};
function compare({opts, deltas, history, closest}, rig) {
  assert.deepEqual(
    deltas,
    rig.routes.map((r) => r.exp.delta),
  );
  const model = createRoomSemantics(rig, opts.bit);
  const trial = opts.cut ? 'cut' : opts.word === 'hL' ? 'grid' : opts.power ? 'phase' : 'retained';
  const t = (totals[trial] ??= {worlds: 0, completed: 0, calls: 0, passed: 0});
  t.worlds++;
  let tick = 0;
  for (const [i, r] of history.entries()) {
    assert.equal(r.tick, tick + r.elapsed);
    assert(r.events.every((e) => e.tick > tick && e.tick <= r.tick));
    tick = r.tick;
    const c = opts.word[i];
    model.drop(c === 'h' ? 'B' : 'C', c === 'h' ? 'helper' : c);
    while (model.status === 'running') model.step();
    const reference = model.history.at(-1);
    if (i) t.calls++;
    if (r.status === 'fail') {
      assert.equal(i, history.length - 1);
      assert(r.cause);
      if (opts.cut) {
        const route = rig.routes.find((r) => r.exp.parts.some((p) => p.id === opts.cut));
        const material = opts.cut.startsWith('C-') ? 'C' : 'B';
        const event = r.events.find((e) => e.port === route.port && e.material === material);
        assert(event && event.tick < closest.tick && closest.tick < r.tick);
        const p = route.exp.circuit.port(opts.cut, 'in').position;
        const d = Math.hypot(...p.map((x, j) => x - 0.04 * closest.position[j]));
        assert.equal(closest.distance, d);
        assert(d < 0.024);
        assert.equal(r.cause, 'escaped');
        assert(r.balls.find((b) => b.material === material).position[1] < -16);
      }
      assert.equal(r.exit, null);
      return;
    }
    for (const key of ['material', 'inlet', 'status', 'held', 'settled', 'old', 'word', 'phase', 'exit'])
      assert.deepEqual(r[key], reference[key]);
    for (const m of ['B', 'C'])
      assert.deepEqual(
        r.events.filter((e) => e.material === m).map((e) => e.port),
        observed(reference.events, m),
      );
    if (i) t.passed++;
  }
  assert.equal(history.length, opts.word.length);
  assert(!opts.cut);
  t.completed++;
}
for (const bit of [0, 1]) {
  const rig = await createCompactRoom({bit});
  try {
    await screen(rig, bit);
    const {bodies} = rig.returnExp;
    assert.equal(bodies.filter((b) => b.drive).length, 19);
    assert.equal(bodies.filter((b) => b.casing).length, 19);
    for (const {exp} of rig.routes) {
      assert(exp.circuit.physicalSupported);
      assert(Math.hypot(...exp.delta) < 1e-9);
    }
    if (!bit) {
      const view = buildDisplay(structuredClone(rig.returnExp));
      for (const b of bodies) {
        const node = view.bodies.get(b.id);
        assert.deepEqual(node.position.toArray(), b.position);
        if (b.casing)
          assert.deepEqual(node.children[1].children[0].position.toArray(), b.casing.position);
      }
    }
    for (const r of records.filter((r) => r.opts.bit === bit)) compare(r, rig);
    assert.equal(rig.tick, 0);
  } finally {
    rig.dispose();
  }
}
if (process.argv[2] === '--replay') {
  const jobs =
    process.argv.length === 3 ? records : process.argv.slice(3).map((n) => records[Number(n)]);
  for (const row of jobs) assert.deepEqual(JSON.parse(JSON.stringify(await run(row.opts))), row);
}
assert.equal(totals.cut.completed, 0);
assert.equal(totals.grid.completed, 16);
assert.deepEqual(totals.retained, {worlds: 10, completed: 5, calls: 43, passed: 38});
for (const r of records.filter((r) => r.opts.word === 'hLLSS'))
  assert.equal(r.history.at(-1).status, 'pass');
console.log(JSON.stringify(totals));
