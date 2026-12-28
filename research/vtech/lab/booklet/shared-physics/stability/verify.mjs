// Fast archive audit. Full deterministic simulation replay is in PROTOCOL.md.
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {gunzipSync} from 'node:zlib';

function records(name) {
  const rows = gunzipSync(readFileSync(new URL(name + '.jsonl.gz', import.meta.url)))
    .toString()
    .trim()
    .split('\n')
    .map(JSON.parse);
  for (const {pass, history} of rows) {
    const last = history.at(-1);
    assert.equal(last.status, pass ? 'pass' : 'fail');
    assert.equal(last.cause === null, pass);
    assert(
      history.every((h, i) => h.elapsed > 0 && h.tick === (i ? history[i - 1].tick : 0) + h.elapsed),
    );
  }
  return rows;
}
const trials = records('trials'),
  rooms = records('room');
const tally = (rows) => [rows.filter((r) => r.pass).length, rows.length];
const stage = (s) => trials.filter((r) => r.stage === s);
assert.deepEqual(tally(trials), [1119, 1524]);
assert.deepEqual(tally(rooms), [7, 8]);
assert.equal(
  new Set(trials.map(({stage, i, source, pass, history, ...launch}) => JSON.stringify(launch))).size,
  trials.length,
);
assert.deepEqual(tally(stage('validate')), [53, 84]);
assert.deepEqual(tally(stage('compact').filter((r) => r.settings.cheeks && r.i === 2)), [0, 9]);
for (const name of ['combined', 'balance']) {
  const groups = Object.groupBy(stage(name), (r) => JSON.stringify(r.settings));
  assert.equal(Object.keys(groups).length, 9);
  for (const rows of Object.values(groups)) {
    assert.equal(rows.length, 17);
    assert(rows.some((r) => !r.pass));
  }
}
for (const bit of [0, 1]) {
  const calls = rooms.filter((r) => r.word === 'hSL' && r.bit === bit);
  assert.deepEqual(tally(calls), [3, 3]);
  assert.deepEqual(calls.map((r) => r.cheeks).sort(), [0.026, 0.027, 0.028]);
  assert(
    calls.every(
      (r) => r.history.at(-1).held && r.history.at(-1).settled && r.history.at(-1).exit === 'Lexit',
    ),
  );
}
const fail = rooms.find((r) => r.word === 'hSSLLL' && r.bit === 1).history.at(-1);
assert.equal(fail.status, 'fail');
assert.equal(fail.phase.H, 0);
const at = (m, p) => fail.events.findLast((e) => e.material === m && e.port === p).tick;
assert(at('C', 'C.exit') < at('B', 'merge3.out'));
console.log(
  'Shared Bit passive variants · isolated and powered passes/totals',
  tally(trials),
  tally(rooms),
);
