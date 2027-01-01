// node bench.mjs [workers] [step in micrometres]. All returned lengths are in metres.
import assert from 'node:assert/strict';
import {availableParallelism} from 'node:os';
import {createBatch} from '../../../../../src/mechanics/batch.js';

const workers = Number(process.argv[2] ?? Math.min(4, availableParallelism()));
const step = Number(process.argv[3] ?? 250);
assert(Number.isSafeInteger(workers) && workers > 0, 'Expected a positive worker count');
assert(Number.isSafeInteger(step) && step > 0, 'Expected a positive integer grid step');
const grid = limit => Array.from({length: 1 + Math.floor(limit / step)}, (_, i) => i * step / 1e6);
const xOffsets = grid(500_000), joinOffsets = grid(250_000);
const cases = xOffsets.length * joinOffsets.length;

async function measure(workers) {
  const start = performance.now();
  const pool = await createBatch(new URL('./search.mjs', import.meta.url), {
    workers, chunkSize: 16, config: {joinOffsets},
  });
  let rows;
  try {
    rows = await pool.map(xOffsets);
  } finally {
    await pool.close();
  }
  const ms = performance.now() - start;
  return {rows, timing: {workers, ms, casesPerSecond: Math.round(cases * 1000 / ms)}};
}

const local = await measure(0);
const parallel = await measure(workers);
assert.deepEqual(parallel.rows, local.rows);
let count = 0, best = null;
for (const row of local.rows) {
  count += row.count;
  if (row.best && (!best || row.best.minSlack > best.minSlack)) best = row.best;
}
console.log(JSON.stringify({
  scope: 'RF height only, maximizing minimum slack at the cycle lower bound',
  stepMicrometres: step, cases, atLowerBound: count, best,
  includingPoolStartupAndClose: [local.timing, parallel.timing],
}, null, 2));
