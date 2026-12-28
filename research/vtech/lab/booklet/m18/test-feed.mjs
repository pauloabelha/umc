// Final merge on the barrel's inlet. The right path carries S1.helper,
// so only a normal B can arrive there. Left accepts either material.
import {createSharedPhysics} from '../shared-physics/index.mjs';
import {barrelFeed} from './feed.mjs';
import assert from 'node:assert/strict';
const orders = [
  ['BC', 'LL'],
  ['BC', 'RL'],
  ['CB', 'LL'],
  ['CB', 'LR'],
];
const settings = {width: 0.9, drop: 0.15, gap: 0.6, nearShift: 0.4};
async function stream(phase, feed, requests, configuration = settings) {
  const rig = await createSharedPhysics({feed: barrelFeed(feed), settings: configuration});
  try {
    outer: for (const [order, sides, offset = 0] of requests) {
      for (let i = 0; i < 2; i++) {
        rig.drop(order[i], sides[i] === 'L' ? 'left' : 'right', i ? -offset : offset);
        while (rig.status === 'running') rig.step();
        if (rig.status === 'fail') break outer;
        const row = rig.history.at(-1);
        if (row.status === 'pass') {
          for (const ball of row.balls) {
            assert(ball.merge.tick < ball.entry.tick && ball.entry.tick < ball.exit.tick);
            assert.equal(ball.exit.port, ball.material === 'C' ? 'X.control' : 'X.helper');
          }
        }
      }
    }
    console.log(JSON.stringify({phase, feed, settings: configuration, requests, history: rig.history}));
  } finally {
    rig.dispose();
  }
}
const phase = process.argv[2] ?? 'all';
if (['all', 'grid', 'pilot'].includes(phase)) {
  for (const x of [-0.02, -0.012, -0.004])
    for (const y of [0.064, 0.072, 0.08])
      for (const request of orders) {
        if (phase === 'pilot')
          await stream('pilot', {x, y}, [request], {...settings, width: 1, nearShift: 0.2});
        else await stream('grid', {x, y}, [request]);
      }
}
if (phase === 'all' || phase === 'holdout') {
  const repeated = [...orders, ...orders, ...orders];
  await stream('center', {}, repeated);
  for (const distance of [0.138, 0.142])
    for (const offset of [-0.025, -0.0125, 0.0125, 0.025])
      await stream(
        'holdout',
        {distance},
        repeated.map(([order, sides]) => [order, sides, offset]),
      );
  for (const cut of ['left', 'right', 'bowl'])
    await stream('cut', {cut}, [orders[cut === 'right' ? 1 : 0]]);
}
