// A boundary condition test. Only this isolated experiment injects marbles
// at recorded M-18 discharge states. No simulated ride uses this code.
import {readFileSync} from 'node:fs';
import {gunzipSync} from 'node:zlib';
import {initPhysics} from '../../m56/physics.mjs';
import {clearance} from './clearance.mjs';
import {createWorld, advance, buildBarrel, admit} from '../shared-physics/components.mjs';
import {localPosition, metres} from '../shared-physics/sorter.mjs';

const archive = gunzipSync(readFileSync(new URL('../joint-room/physics.jsonl.gz', import.meta.url)))
  .toString()
  .trim()
  .split('\n')
  .map((line) => JSON.parse(line));

function trial(entries, rim, dzMM = 0, factor = 1, rimSegments = [1, 2], cut = null) {
  const world = createWorld();
  try {
    const {sorters} = buildBarrel(world, {rim, rimSegments}, cut);
    const [X] = sorters;
    const balls = [],
      out = {},
      contact = {B: {}, C: {}};
    for (let tick = entries[0].tick; tick <= entries[1].tick + 1250; tick++) {
      for (const e of entries)
        if (tick === e.tick) {
          const p = metres(e.position),
            v = [...e.velocity];
          if (e.material === 'B') {
            p[2] += dzMM / 1000;
            v[0] *= factor;
          }
          const b = admit(world, e.material, p, v);
          const [x, y, z] = e.spin;
          b.body.setAngvel({x, y, z}, true);
          balls.push(b);
        }
      advance(world, balls, sorters);
      for (const b of balls) {
        if (out[b.material]) continue;
        const hits = contact[b.material];
        world.contactPairsWith(b.collider, (other) => {
          const id = X.colliders.get(other.handle);
          if (!id || hits[id]) return;
          world.contactPair(b.collider, other, (m) => {
            for (let i = 0; i < m.numContacts(); i++)
              if (m.contactImpulse(i) > 0) hits[id] = tick - entries[0].tick + 1;
          });
        });
        const q = localPosition(b.body);
        const port = X.observe(b.prev, q, b.body.linvel());
        if (port) out[b.material] = {port, elapsed: tick - entries[0].tick + 1, q};
        b.prev = q;
      }
      if (out.B && out.C) break;
    }
    return {
      rim,
      rimSegments,
      dzMM,
      factor,
      cut,
      contact,
      clearanceMM: cut ? null : clearance(X, rim),
      out,
      pass: out.B?.port === 'near' && out.C?.port === 'far',
    };
  } finally {
    world.free();
  }
}
export async function* screen() {
  await initPhysics();
  const training = new Set(['146/69152', '162/386830', '146/6062', '146/40082']);
  const seen = new Set();
  for (const index of [146, 162, 64, 65, ...Array.from({length: 22}, (_, i) => 144 + i)]) {
    for (const h of archive[index].history) {
      const events = h.events.filter((e) => e.port === 'B.out');
      for (let i = 0; i + 1 < events.length; i += 2) {
        const pair = events.slice(i, i + 2);
        const source = index + '/' + pair[0].tick;
        const key = JSON.stringify(pair.map(({tick, ...v}) => [tick - pair[0].tick, v]));
        if (seen.has(key)) continue;
        seen.add(key);
        if (training.has(source)) {
          for (const rimSegments of [[0, 1, 2], [1], [2], [0, 1], [1, 2]])
            for (const rim of [0.23, 0.3, 0.35, 0.4, 0.45, 0.5])
              yield {stage: 'screen', source, ...trial(pair, rim, 0, 1, rimSegments)};
          for (const cut of ['X/strip', 'X/near', 'X/far'])
            yield {stage: 'cut', source, ...trial(pair, 0.4, 0, 1, [1, 2], cut)};
          if (pair[0].tick <= 40082) continue;
          // Both challenging passages already touch +z side of the discharge.
          // Move inward only to avoid intersecting the outlet wall at injection.
          for (const dzMM of [-1, -0.5, 0])
            for (const factor of [0.95, 1, 1.05]) {
              if (!dzMM && factor === 1) continue;
              yield {stage: 'stress', source, ...trial(pair, 0.4, dzMM, factor)};
            }
        } else yield {stage: 'holdout', source, ...trial(pair, 0.4)};
      }
    }
  }
}
if (process.argv[1]?.endsWith('/separation/screen.mjs')) {
  for await (const record of screen()) console.log(JSON.stringify(record));
}
