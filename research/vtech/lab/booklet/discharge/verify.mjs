import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {gunzipSync} from 'node:zlib';
import {buildBoard} from '../connected/board.mjs';
import {cases} from '../connected/campaign.mjs';
import {compareTrace} from '../connected/comparison.mjs';
import {trial} from '../connected/trial.mjs';

const read = (name) =>
  gunzipSync(readFileSync(new URL(name + '.jsonl.gz', import.meta.url)))
    .toString()
    .trim()
    .split('\n')
    .map(JSON.parse);
const old = JSON.parse(gunzipSync(readFileSync(new URL('./jam.json.gz', import.meta.url))));
const {history} = read('../connected/physics').find(
  (r) => r.stage === 'validation' && r.opts.word === 1,
);
assert.deepEqual(old.history, history);
assert.equal(history.at(-1).cause, 'no crossing for 50 s');
assert(old.path.some(([tick, , , , , , , r]) => tick > 64000 && r < 110));

const grid = read('grid');
assert.equal(grid.length, 720);
const reference = grid.slice(0, 40);
assert.equal(
  new Set(reference.map((r) => JSON.stringify([r.sample.position, r.sample.velocity, r.sample.spin])))
    .size,
  40,
);
const profiles = [];
for (let b = 0; b < 3; b++) {
  const scores = [];
  for (let t = 0; t < 6; t++) {
    const start = (6 * b + t) * 40;
    let diagnostic = 0,
      transfer = 0;
    for (const [i, r] of grid.slice(start, start + 40).entries()) {
      assert.equal(r.throat, (18.5 + t / 2) / 1000);
      assert.deepEqual(r.separatorProfile, {rim: 0.4, balance: (25 + b) / 10});
      assert.deepEqual(r.sample, reference[i].sample);
      if (r.cause) continue;
      assert(r.held && r.settled && !r.remaining.length);
      for (const [material, port] of [
        ['B', 'X.helper'],
        ['C', 'X.control'],
      ]) {
        assert.deepEqual(
          r.events.filter((e) => e.material === material).map((e) => e.port),
          ['merge3.out', 'B.out', port],
        );
      }
      if (i < 28) diagnostic++;
      else transfer++;
    }
    scores.push([diagnostic, transfer]);
  }
  profiles.push(scores);
}
assert.deepEqual(profiles, [
  [
    [28, 11],
    [28, 11],
    [28, 12],
    [28, 12],
    [28, 12],
    [28, 11],
  ],
  [
    [27, 10],
    [27, 12],
    [28, 12],
    [26, 12],
    [28, 12],
    [28, 12],
  ],
  [
    [27, 9],
    [27, 12],
    [28, 12],
    [28, 12],
    [28, 12],
    [28, 12],
  ],
]);
const isolated = grid.filter(
  (r, i) => r.separatorProfile.balance === 2.6 && i % 40 >= 25 && i % 40 < 28,
);
assert.equal(isolated.length, 18);
const misses = isolated.filter((r) => r.cause);
assert.equal(misses.length, 1);
assert.equal(misses[0].cause, 'escaped');
assert.equal(misses[0].throat, 0.019);
const refine = read('refine');
const adverse = [
  ...new Map(grid.filter((r) => r.cause).map((r) => [JSON.stringify(r.sample), r.sample])).values(),
];
assert.equal(adverse.length, 10);
assert.equal(refine.length, 40);
for (const [i, mm] of [18.75, 19.25, 20.25, 20.75].entries()) {
  const slice = refine.slice(10 * i, 10 * i + 10);
  assert.deepEqual(
    slice.map((r) => r.sample),
    adverse,
  );
  assert(slice.every((r) => r.throat === mm / 1000 && r.separatorProfile.balance === 2.6));
  assert.equal(slice.filter((r) => !r.cause).length, i === 0 ? 7 : 10);
}
const programs = (await cases()).filter((r) =>
  ['series', 'validation', 'factor', 'endurance', 'cut'].includes(r.stage),
);
programs.push({stage: 'removed', opts: {...old.opts, cut: 'R0/P-lift1'}});
const records = read('board');
assert.equal(records.length, programs.length);
const rig = await buildBoard(0);
const {component} = rig;
rig.dispose();
function check({opts, history}) {
  let tick = 0,
    word = opts.word;
  assert.equal(history[0].status, 'waiting');
  for (const [i, row] of history.entries()) {
    assert.equal(row.old, word);
    assert.equal(row.tick, tick + row.elapsed);
    assert.equal(row.inlet, i ? 'in' : 'helper');
    assert.deepEqual(
      row.balls.map((b) => b.id),
      ['helper@R0', 'helper@R1', ...(i ? ['control@' + i] : [])],
    );
    for (const event of row.events) {
      assert(event.tick > tick && event.tick <= row.tick);
      for (const v of [event.position, event.velocity, event.spin])
        assert(v.length === 3 && v.every(Number.isFinite));
    }
    const result = compareTrace(word, row, component);
    if (row.status === 'fail') {
      assert(i > 0 && i === history.length - 1 && row.cause && !result.ok && row.errors.length);
      // Remove the verdict. The actual observations must independently
      // contradict the contract, including a wrong path to a correct exit.
      assert(!compareTrace(word, {...row, status: 'pass', cause: null}, component).ok);
      return false;
    }
    assert(result.ok, result.errors.join('\n'));
    if (i) {
      assert.equal(row.status, 'pass');
      assert.equal(row.exit, word ? 'decremented' : 'zero');
      assert(row.exitTick > tick && row.exitTick <= row.tick);
      if (!word) {
        const returns = row.events.filter((e) => e.material === 'B' && e.port.endsWith('/merge3.out'));
        assert.equal(returns.length, 4);
        assert(row.tick - returns.at(-1).tick >= 1440);
        assert(returns.at(-1).tick > row.exitTick);
      }
      word = Math.max(0, word - 1);
    }
    assert.equal(row.word, word);
    tick = row.tick;
  }
  assert.equal(history.length, 1 + (opts.count ?? 1));
  return true;
}

const pilots = read('pilots');
const failed = pilots.filter((row) => !check(row));
for (const gapMM of [6, 8, 10]) {
  const shifted = pilots.find((r) => r.gapMM === gapMM && r.opts.delay === -0.25 && r.opts.count === 3);
  assert.deepEqual(
    shifted.history.slice(1).map((h) => h.exit),
    ['decremented', 'zero', 'zero'],
  );
}
for (const name of ['ten-8', 'ten-10']) {
  const last = failed.find((r) => r.run === name).history.at(-1);
  assert.equal(last.cause, 'escaped');
  assert.equal(last.events.at(-1).port, 'R0/merge3.out');
}
const stats = {};
for (const [i, record] of records.entries()) {
  const {stage, opts} = programs[i];
  assert.equal(record.stage, stage);
  assert.deepEqual(record.opts, {...opts, verbose: true, throat: 0.019});
  const ok = check(record);
  // In the phase-only challenge C left the tray, crossed S0's
  // helper lane and returned. Even a correct terminal and word fail.
  const extra = stage === 'factor' && opts.delay === -0.25;
  if (extra) {
    const last = record.history.at(-1);
    const inlet = last.events.find((e) => e.port === 'R0/merge2.out' && e.material === 'C');
    for (const field of ['position', 'velocity', 'spin'])
      assert.deepEqual(misses[0].sample[field], inlet[field]);
    assert.equal(last.cause, 'trace mismatch');
    assert.equal(last.exit, 'zero');
    assert.equal(last.word, 0);
    assert(last.events.some((e) => e.material === 'C' && e.port === 'R0/S0.helper'));
  }
  assert.equal(ok, !opts.cut && !extra, JSON.stringify(opts));
  const group = (stats[stage] ??= {worlds: 0, completed: 0, passed: 0});
  group.worlds++;
  if (ok) group.completed++;
  group.passed += record.history.filter((h) => h.status === 'pass').length;
  // Replay the actual default profile. No recorded state is loaded.
  if (process.argv.includes('--replay') && (process.argv.length === 3 || process.argv.includes(stage))) {
    assert.deepEqual(JSON.parse(JSON.stringify((await trial(opts)).history)), record.history);
  }
}
const zero = records[0].history[1];
for (const e of zero.events)
  assert(!compareTrace(0, {...zero, events: zero.events.filter((x) => x !== e)}, component).ok);
console.log('DECJZ', {profiles, pilots: pilots.length, rejected: failed.length, ...stats});

// The two perfect isolated scores are hypotheses. Compare them on the
// identical installed cases, counting an early termination as a failure.
const alternatives = read('comparison');
const installed = programs.filter((p) => !p.opts.cut);
const compare = [
  ...[0.0195, 0.0205].flatMap((throat) =>
    installed.map(({opts, stage}) => ({stage, opts: {...opts, throat}})),
  ),
  ...programs
    .filter((p) => p.opts.cut)
    .map(({opts, stage}) => ({stage, opts: {...opts, throat: 0.0205}})),
  ...[{}, {throat: 0.0205}].flatMap((profile) =>
    [-1, 1].map((sign) => ({
      stage: 'transfer',
      opts: {word: 1, count: 2, ...profile, delay: sign * 0.1875, offset: sign * 0.0125},
    })),
  ),
];
assert.equal(alternatives.length, compare.length);
for (const [i, r] of alternatives.entries()) {
  const {stage, opts} = compare[i];
  assert.deepEqual(r.opts, {...opts, verbose: true});
  const endurance = stage === 'endurance';
  const nominal = stage === 'series' && opts.word === 3 && opts.throat === 0.0195;
  assert.equal(check(r), !opts.cut && !endurance && !nominal, r.run);
  const last = r.history.at(-1);
  if (endurance || nominal) {
    assert.equal(r.history.length, nominal ? 5 : 4);
    assert.equal(last.cause, endurance && opts.throat === 0.0195 ? 'escaped' : 'phase not restored');
  }
  if (endurance && opts.throat === 0.0205) {
    const end = last.events.filter((e) => /^R1\/(merge3|B)\.out$/.test(e.port)).slice(-3);
    assert.deepEqual(
      end.map((e) => [e.material, e.port, e.tick]),
      [
        ['C', 'R1/merge3.out', 478497],
        ['C', 'R1/B.out', 479436],
        ['B', 'R1/merge3.out', 485321],
      ],
    );
  }
  if (process.argv.includes('--compare'))
    assert.deepEqual(JSON.parse(JSON.stringify((await trial(opts)).history)), r.history);
}
console.log('Alternate installations and transfer', alternatives.length);

// Complete the nine signed combinations without pretending the series,
// validation and factor prefixes are additional independent trials.
const signed = read('signed');
const missing = [
  [-1, 0.25],
  [1, -0.25],
  [1, 0],
  [1, 0.25],
].map(([mm, delay]) => ({word: 1, count: 2, offset: mm / 40, delay, verbose: true}));
assert.deepEqual(
  signed.map((r) => r.opts),
  [...missing, ...missing],
);
for (const [i, archive] of [read('../connected/physics'), records].entries()) {
  const worlds = archive
    .filter(
      ({opts, stage}) =>
        ['series', 'validation', 'factor'].includes(stage) && opts.word === 1 && opts.delay !== -0.125,
    )
    .concat(signed.slice(4 * i, 4 * i + 4));
  const scores = [];
  for (const mm of [-1, 0, 1])
    for (const delay of [-0.25, 0, 0.25]) {
      const matches = worlds.filter(
        ({opts}) => (opts.offset ?? 0) === mm / 40 && (opts.delay ?? 0) === delay,
      );
      assert.equal(matches.length, 1);
      const [{opts, history}] = matches;
      const ok = check({opts: {...opts, count: 2}, history: history.slice(0, 3)});
      assert.equal(history[1].status, 'pass');
      assert.equal(ok, !(delay === -0.25 && (i ? mm >= 0 : mm === -1)));
      scores.push(ok);
    }
  console.log(
    i ? 'Revised' : 'Original',
    'signed pairs',
    scores.filter(Boolean).length,
    'of',
    scores.length,
  );
}
const double = signed[5].history[2];
assert.equal(double.cause, 'trace mismatch');
assert.equal(double.exit, 'zero');
assert.equal(double.word, 0);
assert.deepEqual(
  double.events
    .filter((e) => e.material === 'C' && e.port === 'R0/merge3.out')
    .slice(0, 2)
    .map((e) => e.tick),
  [54146, 54415],
);
if (process.argv.includes('--compare')) {
  for (const {opts, history} of signed.slice(4))
    assert.deepEqual(
      JSON.parse(JSON.stringify((await trial({...opts, verbose: false})).history)),
      history,
    );
}

// Extend, rather than concatenate, the deterministic 00 sequence.
const [extended] = read('extended');
assert.deepEqual(extended.opts, {word: 0, count: 8, verbose: true});
assert.deepEqual(extended.history.slice(0, 5), records.find((r) => r.stage === 'endurance').history);
assert(check(extended));
console.log(
  'Consecutive zero requests',
  extended.history.filter((h) => h.status === 'pass').length,
  'of 8',
);
if (process.argv.includes('--compare'))
  assert.deepEqual(
    JSON.parse(JSON.stringify((await trial({word: 0, count: 8})).history)),
    extended.history,
  );
