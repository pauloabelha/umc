// Component bench. Initialize a sampled upstream state once, then let Rapier
// run. No post-admission intervention, no programmed path or timing feedback.
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {gunzipSync} from 'node:zlib';
import {Circuit} from '../../../../../src/circuit.js';
import {straightTrack} from '../../../../../src/components/straight-track.js';
import {initPhysics, DT} from '../../m56/physics.mjs';
import {cubeWheel} from '../compact/wheel.mjs';
import {trimInlet} from '../compact-room/trim.mjs';
import {describeParts} from '../m08/assembly.mjs';
import {mountRoute} from '../returns/lift.mjs';
import {advance, createWorld, admit} from '../shared-physics/components.mjs';
import {metres} from '../shared-physics/sorter.mjs';
import {clearance} from '../loop/clearance.mjs';
import {confluence} from './confluence.mjs';

const origin = [-0.0968, -0.4154, 0.3274];
const relay = {trim: false, span: 0.068, leftHeight: 0.0102025974025974, rightBack: 0.0712};
const wheel = trimInlet(cubeWheel({trim: true}));
const receiver = straightTrack({length: 0.12});
const link = (a, b) => ({from: {component: a, port: 'out'}, to: {component: b, port: 'in'}});

function fixture(options) {
  const paired = options.trim === false;
  const dir = paired ? 1 : -1,
    yaw = (-dir * Math.PI) / 2;
  const position = paired ? [0.046, -0.1062, 0.1212] : origin;
  const guide = confluence(options);
  const id = paired ? 'merge0' : 'merge1';
  const parts = [guide.instantiate(id, {position, yaw})];
  const start = new Circuit(parts).port(id, 'out').position;
  parts.push(wheel.instantiate('lift', {position: start, yaw}));
  const end = new Circuit(parts).port('lift', 'out').position;
  parts.push(receiver.instantiate('tail', {position: end, yaw}));
  const exp = describeParts(new Circuit(parts, {connections: [link(id, 'lift'), link('lift', 'tail')]}));
  assert.deepEqual(clearance(exp), []);
  assert(exp.circuit.physicalSupported);
  for (const input of ['left', 'right'])
    for (const material of ['B', 'C']) {
      const token = {id: 'injected', material};
      const {output, marble} = exp.circuit.pass(id, token, input);
      assert.equal(output, 'out');
      assert.equal(marble, token);
    }
  return {exp, start, end, dir};
}

function trial(rig, launch, delay, cut = null) {
  const {exp, start, end, dir} = rig;
  const world = createWorld();
  const target = [end[0], end[1], end[2] + dir * 0.08];
  try {
    const mount = mountRoute(world, exp, {delay, cut});
    const ball = admit(world, launch.material ?? 'B', launch.position, launch.velocity);
    const [x, y, z] = launch.spin;
    ball.body.setAngvel({x, y, z}, true);
    const record = {launch, delay, cut};
    let prev = launch.position;
    for (let tick = 1; tick <= 8 / DT; tick++) {
      mount.advance(tick * DT);
      advance(world, [ball], []);
      const position = Object.values(ball.body.translation());
      const speed = Object.values(ball.body.linvel());
      const crossed = (p) =>
        (prev[2] - p[2]) * dir < 0 &&
        (position[2] - p[2]) * dir >= 0 &&
        Math.abs(position[0] - p[0]) < 0.021 &&
        position[1] > p[1] &&
        position[1] < p[1] + 0.04 &&
        speed[2] * dir > 0;
      if (crossed(start)) record.entry = {tick, position, speed};
      if (crossed(end)) record.exit = {tick, position, speed};
      if (position[1] < start[1] - 0.12 || crossed(target) || tick === 8 / DT) {
        record.pass = Boolean(
          record.entry && record.exit && record.entry.tick < record.exit.tick && crossed(target),
        );
        return {...record, tick, position, speed};
      }
      prev = position;
    }
  } finally {
    world.free();
  }
}

function* recorded(paired) {
  const rows = gunzipSync(readFileSync(new URL('../compact-room/physics.jsonl.gz', import.meta.url)))
    .toString()
    .trim()
    .split('\n');
  for (const [run, s] of rows.entries())
    for (const h of JSON.parse(s).history)
      for (const e of h.events) {
        if (!(paired ? /^[CH]\.return$/ : /^S[01]\.helper$/).test(e.port)) continue;
        assert.equal(e.material, e.port === 'C.return' ? 'C' : 'B');
        yield {run, ...e, position: metres(e.position)};
      }
}

function* grid() {
  for (const side of [-1, 1])
    for (const speed of [0.26, 0.36])
      for (const offset of [-0.005, 0.005])
        yield {
          side,
          speed,
          offset,
          position: [origin[0] + side * 0.099 + offset, origin[1] + 0.0108, origin[2]],
          velocity: [0, 0, -speed],
          spin: [-speed / 0.0108, 0, 0],
        };
}

// Compact rows identify the exact upstream event or all varied grid inputs.
// Raw mode includes continuous states at both ends of the wheel. A transfer
// counts only if the ball also reaches the receiver plane, 80 mm beyond.
function emit(options, r) {
  const {launch: l, delay, cut, entry, exit, tick, position, pass} = r;
  const source = l.port
    ? {run: l.run, port: l.port, at: l.tick}
    : {side: l.side, speed: l.speed, offset: l.offset, delay};
  const row = {
    length: options.length,
    drop: options.drop,
    ...source,
    cut: cut ?? undefined,
    entry: entry?.tick,
    exit: exit?.tick,
    tick,
    pass,
  };
  if (!pass) row.position = position;
  console.log(JSON.stringify(process.argv.includes('--raw') ? {...options, ...r} : row));
}

await initPhysics();
const modes = ['quick', 'grid', 'recorded', 'paired'];
const mode = process.argv[2] ?? 'quick';
if (mode !== 'all' && !modes.includes(mode)) throw Error('Expected all or ' + modes.join(', '));
for (const kind of mode === 'all' ? modes : [mode]) {
  const paired = kind === 'paired';
  for (const drop of paired ? [0.075, 0.12] : [0, 0.06, 0.12])
    for (const length of kind === 'grid' ? [0.54, 0.6, 0.66] : [0.6]) {
      const options = paired ? {length, drop, ...relay} : {length, drop};
      const rig = fixture(options);
      function run(launch, delay, cut) {
        const r = trial(rig, launch, delay, cut);
        emit(options, r);
        return r;
      }
      if (kind === 'recorded' || paired) {
        // Use the integer aperture-crossing time on an unshifted shaft.
        // The recorded pose, spin and velocity come from the old 19-wheel room.
        for (const l of recorded(paired)) run(l, l.tick * DT);
      } else if (kind === 'grid') {
        for (const l of grid()) for (const delay of [0, 0.33, 0.67]) run(l, delay);
      } else {
        for (const side of [-1, 1]) {
          const l = [...grid()].find((x) => x.side === side);
          assert(run(l, 0).pass);
          assert(!run(l, 0, 'merge1').pass);
        }
      }
    }
}
