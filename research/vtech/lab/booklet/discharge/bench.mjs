// Single admission from an actual Y outlet. Restore only the initial
// conditions. The drive runs open-loop and all measurements are read-only.
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {gunzipSync} from 'node:zlib';
import {Vector3, Quaternion} from 'three';
import {Circuit} from '../../../../../src/circuit.js';
import {DT} from '../../m56/physics.mjs';
import {buildBoard} from '../connected/board.mjs';
import {createWorld, admit, advance} from '../shared-physics/components.mjs';
import {cubeWheel} from '../compact/wheel.mjs';
import {trimInlet} from '../compact-room/trim.mjs';
import {mountRoute} from '../returns/lift.mjs';

const control = String(
  gunzipSync(readFileSync(new URL('../connected/physics.jsonl.gz', import.meta.url))),
)
  .trim()
  .split('\n')
  .map((s) => JSON.parse(s))
  .find((r) => r.stage === 'validation' && r.opts.word === 1);
const event = control.history
  .at(-1)
  .events.find((e) => e.port === 'R0/merge0.out' && e.material === 'C');
assert.equal(event.tick, 57836);

async function fixture() {
  const board = await buildBoard(1);
  try {
    const route = board.rooms[0].returnExp;
    const ports = route.parts.find((p) => p.id === 'P-lift1').ports;
    const guide = route.bodies.filter((b) => b.owner === 'merge0');
    assert(guide.length);
    return (gap) => {
      const lift = trimInlet(cubeWheel({trim: true, clearance: gap == null ? gap : gap / 1000}));
      const circuit = new Circuit([
        lift.instantiate('P-lift1', {position: ports.in, yaw: -Math.PI / 2}),
      ]);
      const bodies = circuit.bodies();
      if (gap === undefined)
        for (const b of bodies) {
          const installed = route.bodies.find((x) => x.id === b.id);
          for (const k of ['shape', 'position', 'rotation', 'drive'])
            assert.deepEqual(b[k], installed[k]);
        }
      return {bodies: [...guide, ...bodies], end: ports.out};
    };
  } finally {
    board.dispose();
  }
}
const vec = (b) => Object.values(b.translation());
function run(rig, opts) {
  const {material = 'C', phase = 0, dx = 0, speed = 1, off = false} = opts;
  const world = createWorld();
  try {
    const delay = control.opts.delay + phase;
    const motor = mountRoute(world, rig, {delay: delay + event.tick * DT});
    const {body: rotor, drive} = motor.drives[0];
    const position = event.position.slice();
    position[0] += dx / 1000;
    const ball = admit(
      world,
      material,
      position,
      event.velocity.map((v) => v * speed),
    );
    const [x, y, z] = event.spin;
    ball.body.setAngvel({x, y, z}, true);
    let prev = position[2],
      samples = 0,
      pocket = null,
      contiguous = true,
      previousHeight = null,
      miss = 0,
      lift = null,
      escaped = false,
      exit = null;
    const origin = new Vector3(...drive.position);
    const shaft = new Quaternion(...drive.rotation).invert();
    const p = new Vector3(),
      fixed = new Vector3(),
      q = new Quaternion();
    const {end} = rig;
    const {ringRadius} = rig.bodies.find((b) => b.drive).visual;
    for (let tick = 1; tick <= 8 / DT; tick++) {
      if (!off) motor.advance(tick * DT);
      advance(world, [ball], []);
      const current = vec(ball.body);
      p.set(...current).sub(origin);
      const height = fixed.copy(p).applyQuaternion(shaft).y;
      p.applyQuaternion(q.copy(rotor.rotation()).invert());
      // Centre inside the straight bore. The 16 mm inscribed pocket radius minus
      // 10.8 mm ball radius leaves 5.2 mm with polygon and solver tolerance.
      if (Math.abs(p.z) < 0.015) {
        const sector = Math.round((Math.atan2(p.x, -p.y) * 4) / Math.PI);
        const a = (sector * Math.PI) / 4;
        const id = (sector + 8) % 8;
        pocket ??= id;
        if (id !== pocket) contiguous = false;
        const distance =
          1000 * Math.hypot(p.x - ringRadius * Math.sin(a), p.y + ringRadius * Math.cos(a));
        miss = Math.max(miss, distance);
        samples++;
        if (previousHeight < 0 && height >= 0 && !lift) lift = {tick, distance, position: current};
        previousHeight = height;
      } else if (pocket !== null && !lift) contiguous = false;
      if (
        prev < end[2] &&
        current[2] >= end[2] &&
        Math.abs(current[0] - end[0]) < 0.032 &&
        Math.abs(current[1] - end[1]) < 0.045
      )
        exit = {tick, position: current, velocity: Object.values(ball.body.linvel())};
      prev = current[2];
      escaped = current[1] < position[1] - 0.2;
      if (exit || escaped || tick === 8 / DT)
        return {
          opts,
          pass: !!(exit && lift && contiguous && miss <= 6.2),
          pocket,
          contiguous,
          tick,
          samples,
          miss,
          lift,
          escaped,
          exit,
          position: current,
        };
    }
  } finally {
    world.free();
  }
}

export function* screen() {
  for (const gap of [4, 6, 8, 10, 12, 14, 16])
    for (const phase of [0, 0.25, 0.5, 0.75])
      for (const dx of [0, -1, 1]) for (const material of ['B', 'C']) yield {gap, phase, dx, material};
}
export function* validation() {
  for (const phase of [0.125, 0.375, 0.625, 0.875])
    for (const dx of [-0.5, 0.5])
      for (const speed of [0.95, 1.05])
        for (const material of ['B', 'C']) yield {phase, dx, speed, material};
}
export async function bench(cases) {
  const fixtureFor = await fixture();
  return Array.from(cases, (opts) => run(fixtureFor(opts.gap), opts));
}
if (process.argv[1]?.endsWith('/discharge/bench.mjs')) {
  const [cmd] = process.argv.slice(2);
  const cases =
    cmd === 'screen'
      ? screen()
      : cmd === 'validation'
        ? validation()
        : process.argv.slice(2).map((s) => JSON.parse(s));
  for (const row of await bench(cases)) console.log(JSON.stringify(row));
}
