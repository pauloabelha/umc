import R from '@dimforge/rapier3d-compat';
import {installRocker, modelGeometry as g} from '../m08/dynamics.mjs';
import {drivePose, add, multiply} from '../../../../../src/geometry/transforms.js';
import {u, metres} from './assembly.mjs';
import {initRapier} from '../mechanisms/rapier.mjs';

const q = ([x, y, z, w]) => ({x, y, z, w});
const point = (b) => {
  const p = b.translation();
  return [p.x, p.y, p.z];
};
const rotation = (b) => {
  const r = b.rotation();
  return [r.x, r.y, r.z, r.w];
};
// Preserve all six faces of every cuboid in the stock-inspired M09 rotor.
// One rigid mesh has the same exterior as 184 moving cuboid colliders.
export function boxes(children) {
  const vertices = [],
    indices = [];
  for (const {shape, position, rotation: r} of children) {
    const n = vertices.length / 3;
    for (let i = 0; i < 8; i++) {
      const x = shape.size.map((w, j) => w * (((i >> j) & 1) - 0.5));
      const rotated = multiply(multiply(r, [...x, 0]), [-r[0], -r[1], -r[2], r[3]]);
      vertices.push(...add(position, rotated));
    }
    for (const face of [
      [0, 4, 6, 2],
      [1, 3, 7, 5],
      [0, 1, 5, 4],
      [2, 6, 7, 3],
      [0, 2, 3, 1],
      [4, 5, 7, 6],
    ]) {
      const [a, b, c, d] = face.map((i) => i + n);
      indices.push(a, b, c, a, c, d);
    }
  }
  return {vertices, indices};
}
export async function physics(exp, {hz = 960, x = 0, z = 0, delay = 0, mass = 0.005, friction = 0.15} = {}) {
  await initRapier();
  const world = new R.World({x: 0, y: -9.81, z: 0});
  world.timestep = 1 / hz;
  world.numSolverIterations = 12;
  world.integrationParameters.lengthUnit = 0.1;
  const fixed = world.createRigidBody(R.RigidBodyDesc.fixed());
  const hinges = exp.bodies
    .filter((b) => b.motion === 'dynamic')
    .map((b) => {
      const pose = exp.circuit.initialState(b.owner);
      return {
        id: b.id,
        site: b.owner === 'B' ? 1 : 0,
        body: installRocker(
          world,
          b.position.map((x) => x / u),
          pose
        ),
      };
    });
  const drives = [];
  for (const b of exp.bodies) {
    if (b.motion === 'dynamic') continue;
    const s = b.shape.kind === 'compound' ? boxes(b.shape.children) : b.shape;
    const collider =
      s.kind === 'box'
        ? R.ColliderDesc.cuboid(...s.size.map((x) => x / 2))
        : R.ColliderDesc.trimesh(
            Float32Array.from(s.vertices),
            Uint32Array.from(s.indices),
            R.TriMeshFlags.FIX_INTERNAL_EDGES
          );
    let body = fixed;
    if (b.drive) {
      const pose = drivePose(b.drive, delay);
      body = world.createRigidBody(
        R.RigidBodyDesc.kinematicPositionBased()
          .setTranslation(...pose.position)
          .setRotation(q(pose.rotation))
      );
      drives.push({id: b.id, body, drive: b.drive});
    } else collider.setTranslation(...b.position).setRotation(q(b.rotation));
    world.createCollider(collider.setFriction(b.friction).setRestitution(b.restitution), body);
  }
  const ball = world.createRigidBody(
    R.RigidBodyDesc.dynamic()
      .setCanSleep(false)
      .setCcdEnabled(true)
      .setTranslation(...add(exp.entry, metres([x, 0, z])))
  );
  world.createCollider(
    R.ColliderDesc.ball(g.radius * u)
      .setMass(mass)
      .setFriction(friction)
      .setRestitution(0),
    ball
  );
  let tick = 0;
  function step() {
    const time = ++tick / hz + delay;
    for (const {body, drive} of drives) {
      const pose = drivePose(drive, time);
      body.setNextKinematicRotation(q(pose.rotation));
    }
    world.step();
  }
  const mechanism = (id, b) => ({id, position: point(b), rotation: rotation(b)});
  const joints = new Map(hinges.map((h) => [h.site, h.body]));
  function angle(i = 0) {
    if (!joints.has(i)) return null;
    const {z, w} = joints.get(i).rotation();
    return 2 * Math.atan2(z, w);
  }
  const spin = (i) => joints.get(i)?.angvel().z ?? null;
  return {
    step,
    get tick() {
      return tick;
    },
    get time() {
      return tick / hz;
    },
    get bit() {
      return hinges.length
        ? hinges.reduce((word, h) => word | (Number(angle(h.site) < 0) << h.site), 0)
        : null;
    },
    get angle() {
      return angle();
    },
    get spin() {
      return spin(0);
    },
    angleAt: angle,
    spinAt: spin,
    get position() {
      return point(ball);
    },
    get velocity() {
      const {x, y, z} = ball.linvel();
      return [x, y, z];
    },
    get mechanisms() {
      return [...hinges.map((d) => mechanism(d.id, d.body)), ...drives.map((d) => mechanism(d.id, d.body))];
    },
    dispose() {
      world.free();
    },
  };
}
