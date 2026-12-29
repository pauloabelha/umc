// Archive order is fixed before testing. Remove duplicate boundary states
// irrespective of the filename or the number of runs that reached one.
import {readFileSync} from 'node:fs';
import {gunzipSync} from 'node:zlib';
import assert from 'node:assert/strict';
const seen = new Set();
function* rows(name) {
  const raw = gunzipSync(readFileSync(new URL(name + '.jsonl.gz', import.meta.url)));
  for (const s of raw.toString().trim().split('\n')) yield JSON.parse(s);
}
function add(sample) {
  const {position, velocity, spin} = sample;
  const key = JSON.stringify([position, velocity, spin]);
  if (seen.has(key)) return;
  seen.add(key);
  console.log(JSON.stringify({sample}));
}
for (const {sample} of rows('arrivals')) add(sample);
assert.equal(seen.size, 28);
for (const {stage, opts, history} of rows('board')) {
  if (stage !== 'series') continue;
  for (const {events} of history)
    for (const {material, position, velocity, spin, port, tick, id} of events) {
      if (material !== 'C' || !/^R[01]\/merge2\.out$/.test(port)) continue;
      const offset = port.startsWith('R1/') ? 1.45 : 0;
      if (seen.size < 40)
        add({
          position: [position[0] - offset, ...position.slice(1)],
          velocity,
          spin,
          sources: [{file: 'board.jsonl.gz', opts, id, tick, port, offset}],
        });
    }
}
assert.equal(seen.size, 40);
