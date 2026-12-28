import {attachCheeks} from './cheeks.mjs';
import {extendTray} from './crest.mjs';
import {guidedFeed} from './feed.mjs';
import {readFileSync} from 'node:fs';
import {gunzipSync} from 'node:zlib';
import {createSharedPhysics} from '../index.mjs';
import {barrelFeed} from '../../m18/feed.mjs';
const runs = (file) =>
  gunzipSync(readFileSync(new URL('../' + file + '.jsonl.gz', import.meta.url)))
    .toString()
    .trim()
    .split('\n')
    .map(JSON.parse);
const prior = [...runs('height-probes'), ...runs('receipts')].filter(
  (row) =>
    row.mode === 'powered' &&
    !row.options.cut &&
    row.options.power?.leftExtension !== 0 &&
    (row.options.power?.neckHeight ?? 0.072) >= 0.064,
);
const entries = (row) =>
  row.history.flatMap((record) => record.events).filter((e) => e.port === 'merge3.out');
const first = prior.find(
  (r) => r.options.bit === 1 && r.requests === 'hSSLLL' && r.options.power.neckHeight === 0.072,
);
const other = prior.find(
  (r) => r.options.bit === 1 && r.requests === 'hSLSLSSLL' && !r.options.power.neckHeight,
);
const samples = prior.flatMap((row) => entries(row).map((e) => ({row, e})));
function selection() {
  const chosen = new Set();
  for (const {row, e} of samples)
    if (
      e.material === 'C' &&
      ((row === first && e.tick === 214440) || (row === other && e.tick === 327808))
    )
      chosen.add(e);
  if (chosen.size !== 2) throw Error('Missing failures');
  for (const m of ['B', 'C']) {
    const subset = samples.filter((s) => s.e.material === m);
    for (const sign of [-1, 1])
      for (const key of ['position', 'velocity']) {
        subset.sort((a, b) => sign * (a.e[key][2] - b.e[key][2]));
        chosen.add(subset[0].e);
      }
  }
  return [...chosen].map((e) => samples.find((s) => s.e === e));
}

// Capture only the launch spin before the first tick. Position and linear
// velocity use the same release API as an ordinary feed.
function initializeSpin(world, input) {
  let count = 0;
  world.forEachRigidBody((body) => {
    if (
      body.isDynamic() &&
      body.numColliders() === 1 &&
      Math.abs(body.mass() - (input.material === 'C' ? 0.004 : 0.002)) < 1e-7
    ) {
      count++;
      const [x, y, z] = input.spin;
      body.setAngvel({x, y, z}, true);
    }
  });
  if (count !== 1) throw Error('Missing sphere');
}
async function test(stage, {row, e}, settings, i) {
  const upstream = stage === 'upstream';
  const y = row.options?.power?.neckHeight ?? 0.072;
  const expected = e.material === 'B' ? 'C' : 'B';
  const partner = upstream
    ? {material: 'B', inlet: 'right'}
    : entries(first).find((r) => r.material === expected);
  let world, neck;
  const rig = await createSharedPhysics({
    settings,
    feed: (w, b) => {
      world = w;
      if (settings.crest) extendTray(b, settings.crest);
      if (settings.cheeks) attachCheeks(w, b, settings.cheeks);
      const {x = -0.004, bottom, throat, taper} = settings;
      const regular = (bottom ? guidedFeed : barrelFeed)({
        x,
        y,
        leftExtension: 0.04,
        bottom,
        throat,
        taper,
      })(w, b);
      if (upstream) {
        neck = regular.neck;
        return {
          ...regular,
          release: (inlet, offset) =>
            inlet === 'right'
              ? regular.release(inlet, offset)
              : {
                  position: e.position.map((v, j) => v * 0.04 + (j === 0 ? x + 0.004 : 0)),
                  velocity: e.velocity,
                },
        };
      }
      // These specimens already crossed merge3.out. The entrance eye therefore
      // cannot see them. Keep all downstream observation obligations.
      neck = regular.neck;
      return {
        ...regular,
        neck: null,
        release: (_, offset) => {
          const input = offset ? partner : e;
          const position = input.position.map(
            (v, i) => v * 0.04 + (input === partner && i === 1 ? y - 0.072 : 0),
          );
          return {position, velocity: input.velocity};
        },
      };
    },
  });
  try {
    for (const [k, input] of [e, partner].entries()) {
      rig.drop(input.material, upstream ? (k ? 'right' : 'left') : 'in', upstream ? 0 : k);
      if (input.spin) initializeSpin(world, input);
      while (rig.status === 'running') rig.step();
      if (rig.status === 'fail') break;
    }
    const record = {
      stage,
      source: row.opts,
      settings,
      i,
      neck,
      primary: e,
      partner,
      pass: rig.status === 'pass',
      history: rig.history,
    };
    console.log(JSON.stringify(record));
  } finally {
    rig.dispose();
  }
}

function* variants(stage) {
  if (stage === 'balance')
    for (const cheeks of [0.026, 0.027, 0.028])
      for (const balance of [2.7, 2.85, 3]) yield {cheeks, balance};
  if (stage === 'combined')
    for (const cheeks of [0.026, 0.027, 0.028])
      for (const crest of [0.008, 0.011, 0.014]) yield {cheeks, crest};
  if (stage === 'compact') yield {cheeks: 0, lip: 0.25};
  if (stage === 'cheeks' || stage === 'compact')
    for (const cheeks of [0.026, 0.027, 0.028]) for (const lip of [0.25, 0.3, 0.35]) yield {cheeks, lip};
  if (stage === 'wall') {
    for (const crest of [0, 0.006, 0.01, 0.014])
      for (const balance of [2.5, 2.6, 2.7]) yield {crest, balance};
  } else if (stage === 'neck') {
    for (const bottom of [0.058, 0.06, 0.062]) for (const lip of [0.25, 0.3, 0.35]) yield {bottom, lip};
  } else if (stage === 'both') {
    for (const crest of [0.004, 0.007, 0.01])
      for (const damping of [0.2, 2, 6]) yield {bottom: 0.062, crest, damping};
  } else if (stage === 'high') {
    for (const crest of [0.016, 0.021, 0.026])
      for (const bottom of [0, 0.058, 0.062]) yield {bottom, crest};
  } else if (stage === 'upstream') {
    yield {x: -0.004};
    for (const x of [-0.01, -0.008, -0.012]) yield {x, bottom: 0.058, throat: 0.013, taper: 0.014};
  }
}
// Keep the same launches even as new powered-room trials are archived.
// Three distinct failures plus four successful arrivals of the two materials.
function compactEntries() {
  const rooms = runs('../compact-room/physics');
  const chosen = [];
  for (const [bit, word, tick] of [
    [0, 'hSSLLL', 207253],
    [0, 'hSLSLSSLL', 73777],
    [1, 'hSSLLL', 105777],
    [0, 'hLLSS'],
    [1, 'hLLSS'],
  ]) {
    const row = rooms.find(
      ({opts}) => opts.bit === bit && opts.word === word && !opts.power && !opts.cut,
    );
    if (!row) throw Error('Missing compact room reference');
    if (tick) {
      const e = entries(row).find((e) => e.tick === tick);
      if (!e) throw Error('Missing compact room escape specimen');
      chosen.push({row, e});
    } else {
      for (const m of ['B', 'C']) chosen.push({row, e: entries(row).findLast((e) => e.material === m)});
    }
  }
  return chosen;
}
function specimens(stage) {
  if (stage === 'compact') return compactEntries();
  if (stage === 'combined' || stage === 'balance') return [...selection(), ...compactEntries()];
  if (stage !== 'upstream') return selection();
  return [first, other].map((row) => ({
    row,
    e: row.history
      .flatMap((record) => record.events)
      .findLast((e) => e.material === 'C' && e.port === 'merge2.out'),
  }));
}

export async function boundaryTrials(stage, shard) {
  const selected = specimens(stage);
  for (const settings of variants(stage))
    for (const [i, s] of selected.entries())
      if (shard === undefined || i % 2 === shard) await test(stage, s, settings, i);
}
