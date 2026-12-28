// Isolate the passive junction and its entire powered bank. Launch once at
// the phase aperture. After that, only Rapier and continuously turning
// wheels move the ball. Success here ends at the collector lip.
import assert from 'node:assert/strict';
import {Circuit} from '../../../../../src/circuit.js';
import {createRoomPhysics} from '../shared-physics/room.mjs';
import {admit, advance, createWorld} from '../shared-physics/components.mjs';
import {DT} from '../../m56/physics.mjs';
import {describeParts} from '../m08/assembly.mjs';
import {clearance} from '../loop/clearance.mjs';
import {mountRoute} from '../returns/lift.mjs';
import {relay} from './relay.mjs';

const swapped = process.argv[3] === 'swapped';
const count = swapped ? 3 : 4;
const drop = swapped ? 0.075 : 0.12;
const target = swapped ? [-0.0442, 0.354, 0] : [-0.1742, 0.4920012987012987, 0];

async function fixture(length) {
  let result;
  const sample = await createRoomPhysics({
    install(world, {phases}) {
      const {join, exp} = relay({phases, to: target, length, count, drop});
      const connections = [
        {from: {component: join.id, port: 'out'}, to: {component: 'P-lift1', port: 'in'}},
        ...exp.connections,
      ];
      const circuit = new Circuit([join, ...exp.circuit.instances], {connections});
      for (const {id, d} of phases.records) {
        const source = id === 'C' ? d.ports.left : d.ports.right;
        const port = circuit.port(join.id, id === 'C' ? 'left' : 'right');
        assert(source.every((x, i) => Math.abs(x - port.position[i]) < 1e-9));
      }
      assert(circuit.physicalSupported);
      result = describeParts(circuit);
      assert.deepEqual(clearance(result), []);
    },
  });
  sample.dispose();
  return result;
}

function trial(exp, {material, offset, speed, delay, cut}) {
  const world = createWorld();
  try {
    const mount = mountRoute(world, exp, {delay, cut});
    const p = exp.circuit.port('merge0', material === 'C' ? 'left' : 'right').position;
    const ball = admit(world, material, [p[0] + offset, p[1] + 0.0108, p[2]], [0, 0, speed]);
    ball.body.setAngvel({x: speed / 0.0108, y: 0, z: 0}, true);
    const checks = exp.parts.slice(0, count + 1).map((part) => part.ports.out);
    const crossings = [];
    let prev = p;
    for (let tick = 1; tick <= 40 / DT; tick++) {
      mount.advance(tick * DT);
      advance(world, [ball], []);
      const q = Object.values(ball.body.translation());
      const ref = checks[crossings.length];
      if (
        ref &&
        prev[2] < ref[2] &&
        q[2] >= ref[2] &&
        Math.abs(q[0] - ref[0]) < 0.025 &&
        q[1] > ref[1] &&
        q[1] < ref[1] + 0.04
      )
        crossings.push(tick);
      const atLip =
        prev[0] > target[0] &&
        q[0] <= target[0] &&
        Math.abs(q[2] - target[2]) < 0.018 &&
        q[1] > target[1] &&
        q[1] < target[1] + 0.04;
      if (atLip || q[1] < -0.45 || tick === 40 / DT) {
        return {
          crossings,
          tick,
          position: q,
          speed: Object.values(ball.body.linvel()),
          pass: atLip && crossings.length === checks.length,
        };
      }
      prev = q;
    }
  } finally {
    world.free();
  }
}

// Speeds bracket simulated phase launches (compact-room/physics.jsonl.gz).
// Vary geometry and phase independently of material. Hold out offsets and
// launch speeds for the central length. The same inputs also test omissions.
const mode = process.argv[2] ?? 'quick';
for (const length of mode === 'grid' ? [0.54, 0.6, 0.66] : [0.6]) {
  const exp = await fixture(length);
  for (const material of ['B', 'C']) {
    const run = (speed, offset, delay, cut = null) => {
      const input = {length, material, speed, offset, delay, cut, count, drop};
      const result = trial(exp, input);
      console.log(JSON.stringify({input, ...result}));
      return result.pass;
    };
    if (mode === 'grid') {
      for (const speed of [0.39, 0.69]) for (const delay of [0, 0.33, 0.67]) run(speed, 0, delay);
    } else if (mode === 'held') {
      for (const speed of [0.48, 0.64])
        for (const offset of [-0.009, 0.009])
          for (const delay of [0.17, 0.5, 0.84]) run(speed, offset, delay);
    } else {
      assert(run(0.6, 0, 0));
      for (const cut of ['merge0', 'P-lift1', 'P-lift2', 'P-lift3', 'P-lift4'].slice(0, count + 1))
        assert(!run(0.6, 0, 0, cut));
    }
  }
}
