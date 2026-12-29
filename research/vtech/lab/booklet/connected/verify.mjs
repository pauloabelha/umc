import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {gunzipSync} from 'node:zlib';
import {buildBoard} from './board.mjs';
import {cases} from './campaign.mjs';
import {compareTrace} from './comparison.mjs';
import {trial} from './trial.mjs';

const raw = gunzipSync(readFileSync(new URL('./physics.jsonl.gz', import.meta.url)));
const records = String(raw)
  .trim()
  .split('\n')
  .map((s) => JSON.parse(s));
assert.deepEqual(
  records.map(({stage, opts}) => ({stage, opts})),
  await cases(),
);
const stats = {};
const {component, links, rooms, dispose} = await buildBoard(0);
const wheels = (exp) => exp.bodies.filter((b) => b.drive).length;
assert.deepEqual(
  rooms.map((r) => wheels(r.returnExp)),
  [8, 8],
);
assert.deepEqual(
  links.map((r) => wheels(r.exp)),
  [0, 0, 2, 4, 5, 0],
);
dispose();
const cuts = new Set();
for (const {stage, opts, history} of records) {
  const t = (stats[stage] ??= {worlds: 0, completed: 0, passed: 0, calls: 0});
  t.worlds++;
  assert.equal(history[0].status, 'waiting');
  let tick = 0,
    word = opts.word;
  for (const [i, row] of history.entries()) {
    assert.equal(row.old, word);
    assert.equal(row.inlet, i ? 'in' : 'helper');
    assert.equal(row.tick, tick + row.elapsed);
    assert.equal(row.balls.length, i ? 3 : 2);
    if (i) assert.equal(row.balls[2].id, 'control@' + i);
    for (const event of row.events) {
      assert(event.tick > tick && event.tick <= row.tick);
      for (const field of ['position', 'velocity', 'spin']) {
        assert.equal(event[field].length, 3);
        assert(event[field].every(Number.isFinite));
      }
    }
    const check = compareTrace(word, row, component);
    tick = row.tick;
    word = row.word;
    if (i) t.calls++;
    if (row.status === 'fail') {
      assert(!check.ok && row.cause && row.errors?.length);
      assert.equal(i, history.length - 1);
      continue;
    }
    assert(check.ok, check.errors.join(' '));
    if (i) {
      assert.equal(row.status, 'pass');
      assert.equal(row.exit, row.old ? 'decremented' : 'zero');
      assert.equal(row.word, Math.max(row.old - 1, 0));
      assert(row.exitTick <= tick);
      const entry = row.events.filter((e) => e.material === 'B' && e.port.endsWith('/merge3.out'));
      if (!row.old) {
        assert.equal(entry.length, 4);
        assert(tick - entry.at(-1).tick >= 1440);
        assert(row.exitTick < entry.at(-1).tick);
      } else assert.equal(entry.length, 0);
      t.passed++;
    }
  }
  if (history.at(-1).status === 'pass') {
    assert.equal(history.length, 1 + (opts.count ?? 1));
    t.completed++;
  }
  if (stage === 'cut') {
    assert.equal(history.at(-1).status, 'fail', opts.cut);
    cuts.add(opts.cut);
  }
}
assert.equal(cuts.size, links.flatMap((r) => r.exp.parts).length);
assert.equal(stats.control.completed, 0);
assert.deepEqual(stats.series, {worlds: 4, completed: 4, passed: 14, calls: 14});
assert.equal(stats.refine.completed, 3);
assert.equal(stats.cut.worlds, 36);
assert.equal(stats.cut.completed, 0);
assert.deepEqual(stats.validation, {worlds: 4, completed: 3, passed: 7, calls: 8});
assert.equal(stats.factor.completed, 4);
assert.deepEqual(stats.endurance, {worlds: 1, completed: 1, passed: 4, calls: 4});
// A fast live solver check is part of the normal suite. The long runs
// are archived, so a compositor or observer change can be checked too.
const series = (word) => records.find((r) => r.stage === 'series' && r.opts.word === word).history;
// This archived series used the untapered collector. The new guide and
// taper are exercised by the discharge study.
const live = await trial({word: 1, throat: null});
assert.deepEqual(JSON.parse(JSON.stringify(live.history)), series(1).slice(0, 2));
const zero = series(0)[1];
for (const event of zero.events) {
  const missing = zero.events.filter((e) => e !== event);
  assert(!compareTrace(0, {...zero, events: missing}, component).ok, event.port);
}
for (const change of [
  {word: 1},
  {exit: 'decremented'},
  {held: false},
  {settled: false},
  {exitTick: zero.tick},
]) {
  assert(!compareTrace(0, {...zero, ...change}, component).ok);
}
console.log('Two Shared Bits, inter-room connectors and terminal Y', stats);
const replay = process.argv.slice(2);
const rows =
  replay[0] === '--replay'
    ? records.filter(
        (r, i) => replay.length === 1 || replay.includes(r.stage) || replay.includes(String(i)),
      )
    : [];
for (const {opts, history} of rows)
  assert.deepEqual(JSON.parse(JSON.stringify((await trial(opts)).history)), history);
