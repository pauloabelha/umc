import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {gunzipSync} from 'node:zlib';
import {createRoomSemantics} from '../shared-physics/semantic.mjs';
import {center, createJointRoom} from './bank.mjs';
import {jointRoom} from './contract.mjs';
import {run} from './pilot.mjs';
import {placements, screenReport} from './screen.mjs';

const lines = (data) =>
  data
    .toString()
    .trim()
    .split('\n')
    .map((s) => JSON.parse(s));
const raw = (name) => readFileSync(new URL('./' + name, import.meta.url));
const trials = lines(gunzipSync(raw('physics.jsonl.gz')));
const screens = lines(raw('screen.jsonl'));
assert.deepEqual(
  screens.map((r) => r.options),
  [...placements()],
);
assert.equal(screens.filter((r) => r.hits.length).length, 6);
for (const {options, ...record} of screens) {
  const {hits} = record;
  assert.equal(hits.length > 0, options.dy === 0.12);
  if (options.x === center.x && options.neck === center.neck)
    assert.deepEqual(JSON.parse(JSON.stringify(await screenReport(options))), record);
}

// Compare the two marbles independently. A total order across both lanes
// is neither an observation of the synchronous machine nor a requirement.
function projected(events, material) {
  return events
    .filter(
      (e) =>
        e.material === material &&
        /^(merge\d(?:\/bowl)?|B\/receiver|X\/strip|S[01]\/strip|[CDH])\./.test(e.port),
    )
    .map((e) => e.port.replace(/\/(bowl|receiver|strip)\./, '.'));
}
const totals = {},
  cuts = new Map(),
  grid = new Set();
async function check({stage, opts, drives, history}) {
  const {bit, word, cut} = opts;
  const rig = await createJointRoom({...opts, cut: null});
  try {
    if (['validation', 'stress', 'cut'].includes(stage)) {
      assert(opts.swapped && opts.x === center.x && opts.balance === center.balance);
      assert.equal(opts.neck ?? 0.066, center.neck);
      assert.equal(opts.dy ?? 0.124, center.dy);
    }
    const leaves = rig.returnExp.parts.map((p) => p.id);
    assert.equal(drives, rig.returnExp.bodies.filter((b) => b.drive && b.owner !== cut).length);
    if (cut) {
      assert(leaves.includes(cut));
      const key = stage + bit;
      if (!cuts.has(key)) cuts.set(key, new Set(leaves));
      assert(cuts.get(key).delete(cut));
      assert.equal(history.at(-1).status, 'fail');
    }
    if (stage === 'grid') {
      const {x, neck = 0.066, dy = 0.124, balance = 2.5} = opts;
      assert(
        opts.swapped &&
          [0, 1].includes(bit) &&
          [-0.008, -0.01, -0.012].includes(x) &&
          [0.065, 0.066, 0.067].includes(neck) &&
          dy === center.dy &&
          balance === center.balance,
      );
      assert.equal(word, 'hLLSS');
      grid.add([bit, x, neck].join('/'));
    }
    const model = createRoomSemantics(rig, bit, jointRoom(bit, rig.routes, rig.topology));
    const t = (totals[stage] ??= {worlds: 0, completed: 0, calls: 0, passed: 0});
    t.worlds++;
    let tick = 0;
    for (const [i, row] of history.entries()) {
      assert.equal(row.tick, tick + row.elapsed);
      assert(row.events.every((e) => e.tick > tick && e.tick <= row.tick));
      tick = row.tick;
      const c = word[i];
      model.drop(i ? 'C' : 'B', i ? c : 'helper');
      while (model.status === 'running') model.step();
      const ref = model.history.at(-1);
      for (const k of ['old', 'material', 'inlet']) assert.equal(row[k], ref[k]);
      if (i) t.calls++;
      if (row.status === 'fail') {
        assert.equal(i, history.length - 1);
        assert.equal(row.exit, null);
        assert(row.cause);
        if (stage === 'validation') {
          assert.equal(word.slice(0, i + 1), 'hSSLL');
          assert.equal(bit, 0);
          assert(row.events.some((e) => e.port === 'X.control' && e.material === 'B'));
        }
        return;
      }
      for (const k of ['status', 'held', 'settled', 'word', 'phase', 'exit'])
        assert.deepEqual(row[k], ref[k]);
      for (const m of ['B', 'C'])
        assert.deepEqual(
          row.events.filter((e) => e.material === m).map((e) => e.port),
          projected(ref.events, m),
        );
      if (i) t.passed++;
    }
    assert.equal(word.length, history.length);
    t.completed++;
  } finally {
    rig.dispose();
  }
}
for (const [index, row] of trials.entries()) {
  try {
    await check(row);
  } catch (e) {
    console.error('trial', index, row.opts);
    throw e;
  }
}
console.log(JSON.stringify(totals));
assert.equal(grid.size, 18);
assert.equal(cuts.size, 4);
for (const remaining of cuts.values()) assert.equal(remaining.size, 0);
assert.deepEqual(
  Object.fromEntries(Object.entries(totals).map(([k, t]) => [k, [t.completed, t.worlds]])),
  {
    single: [2, 2],
    paired: [17, 18],
    height: [1, 18],
    offset: [15, 22],
    grid: [18, 18],
    'heavy-validation': [18, 18],
    'heavy-stress': [2, 4],
    'heavy-cut': [0, 44],
    validation: [16, 18],
    stress: [3, 4],
    cut: [0, 44],
    'paired-validation': [17, 18],
    'paired-stress': [4, 4],
  },
);
// Demand identical plans of experimentation across the three fixtures,
// including the suffix that could not be attempted after a failure.
for (const phase of ['validation', 'stress']) {
  const suite = (prefix) =>
    trials
      .filter((t) => t.stage === prefix + phase)
      .map(({opts: {word, bit, offset, delay}}) => [word, bit, offset, delay]);
  const chosen = suite('');
  assert.equal(new Set(chosen.map((item) => JSON.stringify(item))).size, chosen.length);
  for (const other of ['heavy-', 'paired-']) assert.deepEqual(suite(other), chosen);
}
if (process.argv[2] === '--replay') {
  const rows = process.argv.length === 3 ? trials : process.argv.slice(3).map((i) => trials[Number(i)]);
  for (const {stage, ...trial} of rows)
    assert.deepEqual(JSON.parse(JSON.stringify(await run(trial.opts))), trial);
}
