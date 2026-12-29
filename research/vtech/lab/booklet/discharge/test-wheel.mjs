import assert from 'node:assert/strict';
import {gunzipSync} from 'node:zlib';
import {readFileSync} from 'node:fs';
import {bench, screen, validation} from './bench.mjs';

const rows = String(gunzipSync(readFileSync(new URL('./wheel.jsonl.gz', import.meta.url))))
  .trim()
  .split('\n')
  .map(JSON.parse);
const opts = [{gap: null}, {}, {off: true}, ...screen(), ...validation()];
const points = rows.slice(0, opts.length);
assert.deepEqual(
  points.map((r) => r.opts),
  opts,
);
const [original, revised, stopped] = points;
assert(!original.pass && !original.exit && original.miss > 20);
assert(!stopped.pass && !stopped.lift && !stopped.exit);
const accepted = [revised, ...points.slice(3)];
for (const r of accepted) {
  assert(r.pass && r.contiguous && !r.escaped);
  assert(Number.isInteger(r.pocket) && r.pocket >= 0 && r.pocket < 8);
  assert(r.samples > 0 && r.miss <= 6.2);
  assert(r.lift.tick > 0 && r.lift.tick < r.exit.tick && r.exit.tick === r.tick);
  assert(r.exit.velocity[2] > 0);
}
const replay = process.argv.includes('--replay') ? opts : opts.slice(0, 3);
assert.deepEqual(await bench(replay), points.slice(0, replay.length));

// Additional through-track assay. Each world retains its motor phase
// for four successive passages in the same order, at two solver rates.
const track = rows.slice(opts.length);
assert.equal(track.length, 60);
const matrix = new Set(),
  cuts = new Set();
for (const {options, history} of track) {
  const {cut, pitch, hz, delay, friction, trials} = options;
  if (cut) {
    assert.equal(history.length, 1);
    assert.notEqual(history[0].status, 'pass');
    cuts.add([cut, pitch, trials[0].material].join('/'));
  } else {
    matrix.add([pitch, hz, delay, friction].join('/'));
    assert.deepEqual(
      trials.map((t) => t.material),
      ['B', 'C', 'C', 'B'],
    );
    assert.equal(history.length, 4);
    let tick = 0;
    for (const h of history) {
      assert.equal(h.start, tick);
      assert.equal(h.status, 'pass');
      assert(tick < h.enter && h.enter < h.out.tick && h.out.tick < h.tick);
      tick = h.tick;
    }
  }
}
for (const pitch of [0.04, 0.056, 0.06]) {
  for (const cut of ['motor', 'retainer', 'in-floor', 'out-floor'])
    for (const material of ['B', 'C']) assert(cuts.has([cut, pitch, material].join('/')));
  for (const hz of [900, 1080])
    for (const delay of [0.13, 0.47, 0.84])
      for (const f of [0.12, 0.24]) assert(matrix.has([pitch, hz, delay, f].join('/')));
}
console.log('Wheel', {
  grid: [...screen()].length,
  validation: [...validation()].length,
  maxRadialErrorMM: Math.max(...accepted.map((r) => r.miss)),
  repeatedPassages: matrix.size * 4,
  cuts: cuts.size,
  oldMissMM: original.miss,
  fixedExitTick: revised.tick,
  live: replay.length,
});
