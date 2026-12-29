// Isolated, open fixture. No powered returns or register.
// Replay only the incoming state at merge2.out. All later contacts belong
// to a fresh world with a freshly admitted B, including the X separation.
// Boundary data are in SI units. Identical inlet states from several runs
// count once and retain all their source references. Reproduce both arms
// from this directory with
//   for mode in '' --merge2; do node neck-assay.mjs $mode neck-assay.jsonl.gz; done | gzip -n | cmp - neck-assay.jsonl.gz
import {readFileSync} from 'node:fs';
import {basename} from 'node:path';
import {gunzipSync} from 'node:zlib';
import {initPhysics, DT} from '../../m56/physics.mjs';
import {buildBarrel, createWorld, admit, advance} from '../shared-physics/components.mjs';
import {localPosition, xyz, metres} from '../shared-physics/sorter.mjs';
import {barrelFeed} from '../m18/feed.mjs';
import {installStack} from '../returns/stack.mjs';
import {swappedTopology} from '../joint-room/contract.mjs';
import {separatorProfile, center} from '../joint-room/bank.mjs';

const refine = process.argv.includes('--refine');
const keepMerge = process.argv.includes('--merge2');
const scope = keepMerge
  ? 'isolated merge2 outlet → merge3 → barrel → X'
  : 'isolated merge3 → barrel → X';

function samples(files) {
  const unique = new Map();
  for (const file of files) {
    const data = readFileSync(file);
    const lines = String(file.endsWith('.gz') ? gunzipSync(data) : data).trim();
    if (!lines) throw Error('Empty trial ' + file);
    for (const line of lines.split('\n')) {
      const {history, opts, incomplete = [], sample, cause} = JSON.parse(line);
      if (sample) {
        if (refine && !cause) continue;
        unique.set(JSON.stringify(sample), sample);
        continue;
      }
      for (const event of [...history.flatMap((row) => row.events), ...incomplete]) {
        const {material, port, position, velocity, spin, id, tick} = event;
        if (material !== 'C' || !/^R[01]\/merge2\.out$/.test(port)) continue;
        const offset = port.startsWith('R1/') ? (opts.spacing ?? 1.45) : 0;
        const local = [position[0] - offset, position[1], position[2]];
        const key = JSON.stringify([local, velocity, spin]);
        if (!unique.has(key)) unique.set(key, {position: local, velocity, spin, sources: []});
        unique.get(key).sources.push({file: basename(file), id, tick, port, offset, opts});
      }
    }
  }
  if (!unique.size) throw Error('Expected recorded C crossings');
  return [...unique.values()];
}

function assay(sample, throat, profile) {
  const world = createWorld();
  try {
    const barrel = buildBarrel(world, profile);
    const feed = barrelFeed({x: -0.01, y: 0.066, leftExtension: 0.04, throat})(world, barrel);
    // A sphere may still touch the sending lip after its centre crosses
    // the outlet plane. Use precisely the mounted merge2 in the second arm.
    if (keepMerge)
      installStack(world, metres(feed.neck), {
        dx: 0.13,
        dy: center.dy,
        omit: [0, 1],
        topology: swappedTopology,
      });
    const release = feed.release('right');
    const helper = admit(world, 'B', release.position, release.velocity);
    const balls = [helper],
      events = [];
    let tick = 0;
    const reading = ({body, material}) => ({
      material,
      tick,
      position: xyz(body),
      velocity: Object.values(body.linvel()),
      spin: Object.values(body.angvel()),
    });
    const settled = () => Math.abs(barrel.angle()) < 0.05 && Math.abs(barrel.mover.angvel().z) < 0.15;
    function step() {
      advance(world, balls, barrel.sorters);
      tick++;
      for (const ball of balls) {
        const {body, prev} = ball;
        if (!body) continue;
        const q = localPosition(body);
        const mark = (port) => events.push({...reading(ball), port});
        const merge = {};
        feed.observe(merge, prev, q, tick);
        if (merge.merge) mark(merge.merge.port);
        const discharge = barrel.crossing(prev, q);
        if (discharge) mark(discharge);
        const exit = barrel.sorters[0].observe(prev, q, body.linvel());
        if (exit) {
          mark(exit === 'near' ? 'X.helper' : 'X.control');
          world.removeRigidBody(body);
          ball.body = null;
        }
        ball.prev = q;
      }
    }
    // Same dwell, release horizon and escape datum as the open B/X bench.
    const dwell = Math.round(1.5 / DT);
    while (tick < dwell) step();
    const held = !!helper.body && barrel.held(helper.prev) && settled();
    const initial = helper.body && reading(helper);
    const result = (cause) => ({
      cause,
      tick,
      held,
      initial,
      events,
      settled: settled(),
      remaining: balls.filter((b) => b.body).map(reading),
    });
    if (!held) return result('preload');
    const control = admit(world, 'C', sample.position, sample.velocity);
    const [x, y, z] = sample.spin;
    control.body.setAngvel({x, y, z}, true);
    balls.push(control);
    while (tick - dwell < Math.round(4 / DT)) {
      step();
      if (balls.some((b) => b.body && b.prev[1] < -2)) return result('escaped');
      if (balls.every((b) => !b.body) && settled()) break;
    }
    if (!settled()) return result('unsettled');
    if (balls.some((b) => b.body)) return result('timeout');
    for (const [material, exit] of [
      ['B', 'X.helper'],
      ['C', 'X.control'],
    ]) {
      const ports = events.filter((e) => e.material === material).map((e) => e.port);
      if (ports.join(' ') !== 'merge3.out B.out ' + exit) return result('wrong path ' + material);
    }
    return result(null);
  } finally {
    world.free();
  }
}
await initPhysics();
const taper = refine || process.argv.includes('--taper');
if (taper && !keepMerge) throw Error('The taper study includes the sending lip');
const args = process.argv.slice(2);
const setting = args.find((s) => s.startsWith('--balance='));
const balance = setting ? Number(setting.slice(10)) : separatorProfile.balance;
if (![2.5, 2.6, 2.7].includes(balance)) throw Error('Outside the balance study');
const fixture = {...separatorProfile, balance};
const inlets = samples(
  args.filter((s) => s !== '--merge2' && s !== '--taper' && s !== '--refine' && s !== setting),
);
const profiles = taper
  ? (refine ? [18.75, 19.25, 20.25, 20.75] : [18.5, 19, 19.5, 20, 20.5, 21]).map((mm) => mm / 1000)
  : [undefined, 0.016, ...[0.013, 0.014, 0.015, 0.016].map((bore) => ({bore}))];
for (const throat of profiles) {
  const profile =
    throat === undefined
      ? 'original'
      : throat.bore
        ? 'bore' + throat.bore * 1000
        : 'transverse' + throat * 1000;
  let pass = 0;
  for (const sample of inlets) {
    const result = assay(sample, throat, fixture);
    if (!result.cause) pass++;
    console.log(
      JSON.stringify({scope, profile, throat, separatorProfile: fixture, dt: DT, sample, ...result}),
    );
  }
  console.error(profile, pass + '/' + inlets.length);
}
