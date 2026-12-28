import assert from 'node:assert/strict';
import {createBranchPhysics} from '../shared-physics/index.mjs';
import {mergeFeed} from './feed.mjs';
const inlets = ['left', 'right'];
const requests = inlets.flatMap((side) => ['B', 'C'].map((m) => [side, m]));
let passes = 0,
  failures = 0;
async function trial(params, bit, stream, cut) {
  const rig = await createBranchPhysics({bit, feed: mergeFeed(params), cut});
  try {
    for (const [side, material] of stream) {
      rig.drop(material, side);
      while (rig.status === 'running') rig.step();
      const r = rig.history.at(-1);
      console.log(JSON.stringify({params, bit, side, material, cut, ...r}));
      assert.equal(r.status, params.cut || cut ? 'fail' : 'pass');
      if (r.status !== 'pass') {
        failures++;
        break;
      }
      passes++;
      const [b] = r.balls;
      assert(b.merge.tick < b.entry.tick && b.entry.tick < b.exit.tick);
      assert.equal(r.old, bit);
      assert.equal(r.word, bit ^ 1);
      assert.equal(b.exit.port, 'S' + r.word + '.' + (material === 'C' ? 'control' : 'helper'));
      assert(r.settled);
      bit = r.word;
    }
  } finally {
    rig.dispose();
  }
}
if (!process.argv.includes('--quick')) {
  for (const yaw of [0, Math.PI / 4, Math.PI / 2])
    for (const height of [0, 0.005, 0.01, 0.015, 0.02])
      for (const bit of [0, 1]) for (const req of requests) await trial({height, yaw}, bit, [req]);
  console.error('grid', passes, failures);
  for (const offset of [-0.001, 0.001])
    for (const distance of [0.138, 0.142])
      for (const bit of [0, 1])
        await trial({offset, distance}, bit, [...requests, ...requests.slice().reverse()]);
  console.error('holdout cumulative', passes, failures);
}
for (const bit of [0, 1]) {
  await trial({}, bit, [...requests, ...requests.slice().reverse()]);
  for (const req of requests) {
    for (const cut of [req[0], 'bowl']) await trial({cut}, bit, [req]);
    await trial({}, bit, [req], bit ? 'D.left' : 'D.right');
  }
}
console.error('overall', passes, failures);
assert.deepEqual([passes, failures], [process.argv.includes('--quick') ? 16 : 200, 24]);
