import {createCompactRoom} from './index.mjs';

export function* cases() {
  for (const bit of [0, 1]) {
    for (const word of ['hLLSS', 'hSSLLL', 'hSLSLSSLL', 'hSLSLL', 'hSSLLS']) yield {bit, word};
    for (const delay of [0, 0.27, 0.68])
      for (const offset of [-0.0125, 0, 0.0125])
        yield {bit, word: 'hL', power: {delay}, offsets: [offset]};
  }
  for (const delay of [0.17, 0.27, 0.37])
    for (const bit of [0, 1]) yield {bit, word: 'hSSLLL', power: {delay}};
  for (const [id, bit] of [
    ['C', 0],
    ['H', 0],
    ['S0', 1],
    ['S1', 0],
  ])
    yield {bit, word: 'hL', cut: id + '-lift1'};
}

// One Rapier world per word including preload. Leave both phases, all
// shafts, the data rocker and the resident marble intact between calls.
export async function run(opts) {
  const {bit, word, power, offsets = [0], cut} = opts;
  if (!/^h[LS]+$/.test(word)) throw Error('Begin with a helper and send L or S');
  const rig = await createCompactRoom({bit, cut, delay: power?.delay});
  try {
    const deltas = rig.routes.map(({exp}) => exp.delta);
    // Record the closest actual center to the removed intake. The
    // expected entry frame is still present in the wiring description.
    const route = cut && rig.routes.find((r) => r.exp.parts.some((p) => p.id === cut));
    const mouth = route && route.exp.circuit.port(cut, 'in').position;
    if (cut && (!mouth || rig.returnExp.parts.some((p) => p.id === cut)))
      throw Error('Unknown or still mounted cut');
    let closest;
    for (const [i, c] of Array.from(word).entries()) {
      rig.drop(c === 'h' ? 'B' : 'C', c === 'h' ? 'helper' : c, offsets[i % offsets.length]);
      while (rig.status === 'running') {
        rig.step();
        if (mouth && i) {
          const q = rig.locations[cut.startsWith('C-') ? 1 : 0];
          const distance = Math.hypot(...mouth.map((x, k) => q[k] * 0.04 - x));
          if (!closest || distance < closest.distance) closest = {tick: rig.tick, distance, position: q};
        }
      }
      if (rig.status === 'fail') break;
    }
    return {opts, deltas, history: rig.history, closest};
  } finally {
    rig.dispose();
  }
}
if (process.argv[1]?.endsWith('/compact-room/pilot.mjs')) {
  const jobs = process.argv[2] === '--all' ? cases() : process.argv.slice(2).map((s) => JSON.parse(s));
  for (const opts of jobs) console.log(JSON.stringify(await run(opts)));
}
