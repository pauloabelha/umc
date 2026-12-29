// Return from the short and long banks. C usually arrives several seconds
// before B. Restore only inlet states. Everything else is a live simulation.
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {gunzipSync} from 'node:zlib';
import {DT, initPhysics} from '../../m56/physics.mjs';
import {createWorld, buildBarrel, admit, advance} from '../shared-physics/components.mjs';
import {localPosition, xyz} from '../shared-physics/sorter.mjs';
import {barrelFeed} from '../m18/feed.mjs';
import {separatorProfile} from '../joint-room/bank.mjs';

const read = (name) =>
  String(gunzipSync(readFileSync(new URL(name + '.jsonl.gz', import.meta.url))))
    .trim()
    .split('\n')
    .map(JSON.parse);
const reference = [
  read('board').find((r) => r.stage === 'endurance'),
  read('comparison').find((r) => r.run === 'test205-12'),
];
function* pairs() {
  for (const {history, opts} of reference)
    for (const call of [1, 2, 3])
      for (const room of ['R0', 'R1']) {
        const [, control, helper] = history[call].events.filter((e) => e.port === room + '/merge3.out');
        assert(control.material === 'C' && helper.material === 'B' && control.tick < helper.tick);
        for (const balance of [2.5, 2.6, 2.7])
          yield {throat: opts.throat, room, call, control, helper, balance};
      }
}
function measure({throat, room, control, helper, balance}) {
  const world = createWorld();
  try {
    const barrel = buildBarrel(world, {...separatorProfile, balance});
    const feed = barrelFeed({x: -0.01, y: 0.066, leftExtension: 0.04, throat})(world, barrel);
    const balls = [],
      events = [];
    function release({material, position, velocity, spin}) {
      const [x, y, z] = position;
      const b = admit(world, material, [x - (room === 'R1' ? 1.45 : 0), y, z], velocity);
      b.body.setAngvel({x: spin[0], y: spin[1], z: spin[2]}, true);
      balls.push(b);
    }
    const settled = () => Math.abs(barrel.angle()) < 0.05 && Math.abs(barrel.mover.angvel().z) < 0.15;
    const delay = helper.tick - control.tick;
    let waiting;
    for (let i = -Math.round(1.5 / DT); i < delay + Math.round(4 / DT); i++) {
      if (i === 0) release(control);
      if (i === delay) {
        const [c] = balls;
        waiting = {
          held: !!c.body && barrel.held(c.prev),
          position: c.body && xyz(c.body),
          angle: barrel.angle(),
          settled: settled(),
        };
        release(helper);
      }
      advance(world, balls, barrel.sorters);
      for (const b of balls) {
        const {body, prev, material} = b;
        if (!body) continue;
        const p = localPosition(body);
        const mark = (port) => events.push({material, port, tick: i + 1, position: xyz(body)});
        const observed = {};
        feed.observe(observed, prev, p, i + 1);
        if (observed.merge) mark(observed.merge.port);
        if (barrel.crossing(prev, p)) mark('B.out');
        const out = barrel.sorters[0].observe(prev, p, body.linvel());
        if (out || p[1] < -2) {
          mark(out ? (out === 'near' ? 'X.helper' : 'X.control') : 'escape');
          world.removeRigidBody(body);
          b.body = null;
        }
        b.prev = p;
      }
      if (waiting && balls.every((b) => !b.body) && settled()) break;
    }
    return {delay, waiting, events, settled: settled()};
  } finally {
    world.free();
  }
}
const samples = [...pairs()];
const record = process.argv.includes('--record');
if (record || process.argv.includes('--replay')) await initPhysics();
if (record) {
  for (const opts of samples) console.log(JSON.stringify({opts, ...measure(opts)}));
} else {
  const rows = read('dwell');
  assert.deepEqual(
    rows.map((r) => r.opts),
    samples,
  );
  const scores = {};
  for (const r of rows) {
    const {opts, delay, waiting, events, settled} = r;
    if (process.argv.includes('--replay'))
      assert.deepEqual(measure(opts), {delay, waiting, events, settled});
    assert.equal(delay, opts.helper.tick - opts.control.tick);
    const path = (m) =>
      events
        .filter((e) => e.material === m)
        .map((e) => e.port)
        .join(' ');
    const pass =
      waiting.held &&
      waiting.settled &&
      settled &&
      events.every((e) => e.tick > delay) &&
      path('B') === 'B.out X.helper' &&
      path('C') === 'B.out X.control';
    const early = opts.throat === 0.0205 && opts.call === 3 && opts.room === 'R1';
    assert.equal(pass, !early);
    if (early) {
      assert(!waiting.held);
      assert.deepEqual(
        events.map((e) => e.port),
        ['B.out', 'X.control'],
      );
      assert(events.every((e) => e.material === 'C' && e.tick < delay));
    }
    const key = [opts.throat, opts.balance].join('/');
    scores[key] = (scores[key] ?? 0) + Number(pass);
    if (!pass) console.log(key, opts.room, opts.call, waiting.held, path('C'), path('B'));
  }
  console.log(scores);
}
