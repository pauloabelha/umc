import {createM18, broadMouthSettings, DT, inTray} from './dynamics.mjs';
import assert from 'node:assert/strict';
const materials = {B: 'ordinary', C: 'metal'};
const settled = (sim) => Math.abs(sim.angle) < 0.05 && Math.abs(sim.angularVelocity) < 0.15;
const pose = (sim) => [sim.angle, sim.angularVelocity];
function repeat(first, count, offset = 0, gap = 1.5) {
  const other = first === 'BC' ? 'CB' : 'BC';
  return Array.from({length: count}, (_, i) => ({order: i % 4 < 2 ? first : other, offset, gap}));
}
function* worlds() {
  const grid = [0, -0.025, 0.025].flatMap((offset) =>
    ['BC', 'CB'].map((order) => ({order, offset, gap: 1.5})),
  );
  for (const mouth of [0.58, 0.6, 0.62])
    for (const balanceY of [-0.3, -0.35, -0.4])
      for (const tilt of [1.35, 1.45, 1.5]) yield ['grid', {mouth, balanceY, tilt}, grid];
  yield ['narrow', {mouth: null}, repeat('BC', 12)];
  for (const first of ['BC', 'CB']) {
    for (const offset of [-0.04, -0.0125, 0.0125, 0.04])
      for (const gap of [1.375, 1.625, 2]) yield ['holdout', {}, repeat(first, 12, offset, gap)];
    yield ['cut', {omitReceiver: true}, repeat(first, 1)];
  }
  yield ['center', {}, repeat('BC', 32)];
  for (const order of ['BB', 'CC'])
    yield ['probe', {}, Array.from({length: 12}, () => ({order, offset: 0, gap: 1.5}))];
}
async function trial(phase, options, requests) {
  const sim = await createM18({...broadMouthSettings, ...options}),
    attempts = [];
  try {
    for (const {order, offset, gap} of requests) {
      const before = sim.tick;
      sim.drop(materials[order[0]], offset);
      for (let i = 0; i < Math.round(gap / DT); i++) sim.step();
      const first = sim.balls.at(-1);
      const held = !first.exit && inTray(first.position) && settled(sim);
      const row = {order, offset, gap, before, first: first.position, single: pose(sim), held};
      attempts.push(row);
      if (!held) {
        row.outcome = 'lost first';
        row.exit = first.exit;
        break;
      }
      sim.drop(materials[order[1]], -offset);
      let min = 0;
      for (let i = 0; i < Math.round(3 / DT); i++) {
        sim.step();
        min = Math.min(min, sim.angle);
      }
      const pair = sim.balls.slice(-2);
      const released = pair.filter((b) => b.exit?.correct).length;
      const outcome = !released
        ? 'no discharge'
        : released < 2
          ? 'partial'
          : !settled(sim)
            ? 'not rearmed'
            : 'pass';
      Object.assign(row, {
        after: sim.tick,
        pair: pair.map((b) => b.exit ?? {retained: b.position}),
        min,
        final: pose(sim),
        outcome,
      });
      if (outcome !== 'pass') break;
      sim.clearExited();
    }
  } finally {
    sim.dispose();
  }
  return {phase, options, planned: requests.length, attempts};
}
const phase = process.argv[2] ?? 'all';
for (const [name, options, requests] of worlds()) {
  if (phase === 'quick' && !['center', 'cut', 'probe', 'narrow'].includes(name)) continue;
  if (phase === 'quick') requests.splice(4);
  else if (phase !== 'all' && phase !== name) continue;
  const result = await trial(name, options, requests);
  console.log(JSON.stringify(result));
  if (name === 'center' || name === 'holdout')
    assert(result.attempts.every((a) => a.outcome === 'pass'));
  if (name === 'cut') assert.equal(result.attempts.at(-1).outcome, 'no discharge');
}
