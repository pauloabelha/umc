import assert from 'node:assert/strict';
import {Circuit} from '../../../../../src/circuit.js';
import R from '@dimforge/rapier3d-compat';
import {cubeWheel} from './wheel.mjs';
import {drivePose} from '../../../../../src/geometry/transforms.js';
import {straightTrack} from '../../../../../src/components/straight-track.js';
import {initRapier} from '../mechanisms/rapier.mjs';
import {boxes} from '../loop/dynamics.mjs';

const q = ([x, y, z, w]) => ({x, y, z, w});
const coords = ({x, y, z}) => [x, y, z];
async function test(options, trace = false) {
  const {
    trim = false,
    pitch = 0.06,
    ratio = 2.25,
    tilt = 0.18,
    friction = 0.18,
    delay = 0,
    hz = 960,
    ballFriction = 0.15,
    cut = null,
    trials = [{}],
  } = options;
  const wheel = cubeWheel({pitch, ratio, tilt, friction, trim}),
    [L, H] = wheel.ports.out.position;
  const circuit = new Circuit(
    [
      wheel.instantiate('wheel'),
      straightTrack({length: 0.08}).instantiate('before', {position: [-0.08, 0, 0]}),
      straightTrack({length: 0.12}).instantiate('after', {position: [L, H, 0]}),
    ],
    {
      connections: [
        ['before', 'wheel'],
        ['wheel', 'after'],
      ].map(([from, to]) => ({from: {component: from, port: 'out'}, to: {component: to, port: 'in'}})),
    },
  );
  assert(circuit.physicalSupported);
  const world = new R.World({x: 0, y: -9.81, z: 0});
  world.timestep = 1 / hz;
  world.numSolverIterations = 12;
  world.integrationParameters.lengthUnit = 0.1;
  const fixed = world.createRigidBody(R.RigidBodyDesc.fixed());
  const entities = circuit.bodies();
  for (const body of entities) if (!body.id.startsWith('wheel/')) body.friction = 0.18;
  const {drive} = entities[0];
  const pose = drivePose(drive, delay);
  const rotor = world.createRigidBody(
    R.RigidBodyDesc.kinematicPositionBased()
      .setTranslation(...pose.position)
      .setRotation(q(pose.rotation)),
  );
  for (const b of entities) {
    if (b.id === 'wheel/' + cut) continue;
    const s = b.shape.kind === 'compound' ? boxes(b.shape.children) : b.shape;
    const c =
      s.kind === 'box'
        ? R.ColliderDesc.cuboid(...s.size.map((x) => x / 2))
        : R.ColliderDesc.trimesh(
            Float32Array.from(s.vertices),
            Uint32Array.from(s.indices),
            R.TriMeshFlags.FIX_INTERNAL_EDGES,
          );
    if (!b.drive) c.setTranslation(...b.position).setRotation(q(b.rotation));
    world.createCollider(
      c.setFriction(b.friction).setRestitution(b.restitution),
      b.drive ? rotor : fixed,
    );
  }
  let tick = 0;
  const history = [];
  try {
    for (const {material = 'B', offset = 0, speed = 0.4, side = 0} of trials) {
      assert(['B', 'C'].includes(material));
      const radius = 0.0108;
      const ball = world.createRigidBody(
        R.RigidBodyDesc.dynamic()
          .setCanSleep(false)
          .setCcdEnabled(true)
          .setTranslation(-0.06, radius, offset)
          .setLinvel(speed, 0, side)
          .setAngvel({x: side / radius, y: 0, z: -speed / radius}),
      );
      world.createCollider(
        R.ColliderDesc.ball(radius)
          .setMass(material === 'B' ? 0.002 : 0.004)
          .setFriction(ballFriction)
          .setRestitution(0),
        ball,
      );
      const start = tick;
      const log = {status: 'timeout', start};
      let x0 = -0.06;
      while (tick - start < 8 * hz) {
        tick++;
        if (cut !== 'motor')
          rotor.setNextKinematicRotation(q(drivePose(drive, tick / hz + delay).rotation));
        world.step();
        const {x, y, z} = ball.translation();
        if (trace && tick % trace === 0)
          console.error(tick, ...coords(ball.translation()).map((v) => (1000 * v).toFixed(1)));
        if (x0 < 0 && x >= 0) log.enter = tick;
        if (x0 < L && x >= L && Math.abs(z) < 0.03 && y > H && y < H + 0.04)
          log.out = {tick, y, z, v: coords(ball.linvel())};
        if (x > L + 0.08 && log.enter && log.out && Math.abs(z) < 0.03 && y > H && y < H + 0.04) {
          log.status = 'pass';
          break;
        }
        if (y < -0.05 || Math.abs(z) > 0.2 || x < -0.1) {
          log.status = 'escape';
          break;
        }
        x0 = x;
      }
      Object.assign(log, {tick, p: coords(ball.translation()), v: coords(ball.linvel())});
      history.push(log);
      if (log.status !== 'pass') break;
      world.removeRigidBody(ball);
    }
  } finally {
    world.free();
  }
  return {options, history};
}
async function quick() {
  const T = await import('three');
  const {describeParts} = await import('../m08/assembly.mjs');
  const {buildDisplay} = await import('../part-view.mjs');
  let inspected = 0;
  for (const pitch of [0.04, 0.056, 0.06]) {
    const lift = cubeWheel({pitch, trim: true});
    const exp = describeParts(new Circuit([lift.instantiate('wheel')]));
    assert.equal(lift.evidence.dimensions.cubePitch, pitch);
    assert.equal(lift.evidence.dimensions.riseLevels, 3);
    assert.deepEqual(lift.ports.out.position, [5 * pitch, 3 * pitch, 0]);
    const {world, bodies} = buildDisplay(exp, true);
    const rotor = exp.bodies.find((b) => b.drive);
    // A seat terminating at the lowest retainer corner must clear
    // every moving vertex, including phases between solver steps.
    const up = new T.Vector3(0, 1, 0).applyQuaternion(new T.Quaternion(...rotor.rotation).invert());
    const face = exp.bodies.find((b) => b.id === 'wheel/retainer');
    const seatTop =
      face.position[1] -
      face.shape.size.reduce((s, c, i) => s + (c * Math.abs(up.getComponent(i))) / 2, 0);
    const {vertices} = boxes(rotor.shape.children);
    let lowest = Infinity;
    for (let i = 0; i < vertices.length; i += 3) {
      const [x, y, z] = vertices.slice(i, i + 3);
      const low = rotor.position[1] + z * up.z - Math.hypot(x, y) * Math.hypot(up.x, up.y);
      lowest = Math.min(lowest, low);
    }
    assert(lowest - seatTop > 0.001, 'Insufficient swept clearance over mounting seat');
    const group = bodies.get(rotor.id);
    const skin = group.getObjectByName('parts');
    for (const t of [0, 0.37]) {
      const pose = drivePose(rotor.drive, t);
      group.position.fromArray(pose.position);
      group.quaternion.fromArray(pose.rotation);
      world.updateMatrixWorld();
      const direction = new T.Vector3(0, 0, -1).applyQuaternion(group.quaternion);
      const ray = (p) =>
        new T.Raycaster(group.localToWorld(p).addScaledVector(direction, -0.1), direction);
      for (let i = 0; i < 8; i++) {
        const boxes = rotor.shape.children;
        const p = boxes
          .slice(i * 16, i * 16 + 16)
          .reduce((s, b) => s.add(new T.Vector3(...b.position)), new T.Vector3())
          .divideScalar(16);
        assert.equal(ray(p).intersectObject(skin).length, 0);
        assert(ray(new T.Vector3(...boxes[128 + i].position)).intersectObject(skin).length > 0);
        inspected++;
      }
    }
    for (const sign of [-1, 1]) {
      const b = bodies.get('wheel/out-wall' + sign);
      for (const key of ['parts', 'colliders']) {
        const end = new T.Box3().setFromObject(b.getObjectByName(key), true);
        assert(Math.abs(end.max.x - 5 * pitch) < 1e-7, 'Miter must meet the outlet plane');
      }
    }
    const flight = await test({pitch, trim: true, trials: [{material: 'B'}, {material: 'C'}]});
    assert.deepEqual(
      flight.history.map((h) => h.status),
      ['pass', 'pass'],
    );
    assert.equal(
      (await test({pitch, trim: true, cut: 'motor', delay: 0.5})).history[0].status,
      'timeout',
    );
  }
  console.log({wheelApertures: inspected, passages: 6, stopped: 3});
}

async function record(options) {
  const row = await test(options);
  console.log(JSON.stringify(row));
  assert.equal(row.history.length, options.trials.length);
  for (const h of row.history) assert.equal(h.status === 'pass', !options.cut);
}
await initRapier();
const mode = process.argv[2] ?? 'quick';
const trim = process.argv.includes('--trim') ? {trim: true} : {};
if (!['quick', 'trial', 'grid', 'validate', 'cuts'].includes(mode)) throw Error('Unknown wheel test');
if (mode === 'quick') await quick();
if (mode === 'trial')
  console.log(JSON.stringify(await test(JSON.parse(process.argv[3] ?? '{}'), +process.argv[4])));
if (mode === 'grid') {
  for (const pitch of [0.04, 0.056, 0.06])
    for (const ratio of [2.1, 2.25, 2.4])
      for (const tilt of [0.14, 0.18, 0.22]) {
        for (const delay of [0, 0.33, 0.67])
          for (const speed of [0.2, 0.65]) {
            await record({...trim, pitch, ratio, tilt, delay, trials: [{speed}]});
          }
      }
}
if (mode === 'validate') {
  const trials = [
    {material: 'B', speed: 0.12, offset: 0.01},
    {material: 'C', speed: 0.35, offset: -0.01, side: 0.03},
    {material: 'C', speed: 0.5, offset: 0.005, side: -0.03},
    {material: 'B', speed: 0.8, offset: -0.005, side: 0.04},
  ];
  for (const pitch of [0.04, 0.056, 0.06])
    for (const [friction, ballFriction] of [
      [0.12, 0.1],
      [0.24, 0.22],
    ])
      for (const delay of [0.13, 0.47, 0.84])
        for (const hz of [900, 1080])
          await record({...trim, pitch, friction, ballFriction, delay, hz, trials});
}
if (mode === 'cuts') {
  for (const pitch of [0.04, 0.056, 0.06])
    for (const material of ['B', 'C'])
      for (const cut of ['motor', 'retainer', 'in-floor', 'out-floor']) {
        await record({...trim, pitch, delay: 0.5, cut, trials: [{material}]});
      }
}
