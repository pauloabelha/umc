import {initRapier} from '../../booklet/mechanisms/rapier.mjs';
// Candidate M-18 physics: a passive tilted load tray, one inlet and one outlet.
// All dimensions/weights are unmeasured hypotheses, not stock certification.
import R from '@dimforge/rapier3d-compat';

export const pitch = 0.04,
  DT = 1 / 960,
  radius = 0.25;
export const nominal = Object.freeze({
  balance: 2.65,
  offset: 0.7,
  balanceY: -0.45,
  tilt: 1.2,
  lip: 0.2,
  damping: 0.2,
  friction: 0.16,
  dropHeight: 0.95,
  receiver: false,
  receiverY: -2.1,
  receiverWidth: 1.1,
  receiverDrop: 0.85,
});
const rot = (a) => ({x: 0, y: 0, z: Math.sin(a / 2), w: Math.cos(a / 2)});
export function trayProfile(p) {
  // The wider upstream sections belong to the rejected intake study only.
  if (p.intake !== undefined && !(p.intake >= 0.5 && p.intake <= 0.6)) throw Error('Invalid M18 intake');
  return [
    [-1.25, 0.32, Math.max(0.35, p.intake ?? 0)],
    [-0.72, 0.17, Math.max(0.43, p.intake ?? 0)],
    [-0.15, 0.02, Math.max(0.51, p.intake ?? 0)],
    [0.45, -0.1, 0.58],
    [0.86, -0.11, 0.58],
    [1.13, 0.03, p.mouth ?? 0.52],
    [1.25, p.lip, p.mouth ?? 0.38],
  ];
}
// Same envelope and leaf IDs in isolation and in the shared world.
// q is the observed marble center in the fixed pivot frame, in cells.
export function inTray([x, y, z]) {
  return x >= -0.99 && x <= 1.25 && Math.abs(z) <= 0.59 && y >= -0.14 && y <= 0.8;
}
export function barrelGeometry({geometry}) {
  return geometry.map((s) => ({
    id: s.moving ? 'B/tray' : 'B/receiver',
    moving: s.moving,
    color: s.moving ? '#81b44e' : '#3479bd',
    position: s.center ?? [0, 0, 0],
    roll: s.angle ?? 0,
    size: s.half?.map((n) => 2 * n),
    vertices: s.vertices,
    indices: s.indices,
  }));
}
// Existing isolated specimen. This remains reproducible independently of later trials.
export const barrelSettings = Object.freeze({
  balance: 2.5,
  balanceY: -0.35,
  tilt: 1.45,
  lip: 0.25,
  friction: 0.1,
  receiver: true,
  receiverY: -2.1,
});

// Development candidate. Use the M-08 marble diameter for common-world
// tests. The original barrelSettings remains an independent reference.
export const broadMouthSettings = Object.freeze({
  ...barrelSettings,
  mouth: 0.6,
  marbleRadius: 0.27,
  receiverWidth: 1,
  receiverDrop: 0.15,
  requireContact: true,
});

// Attach just the physical part and its optional receiver. The caller owns
// the world, gravity, clock, marbles and observations. Position is in metres,
// rotation in [x,y,z,w], geometry and local port frames in 40 mm cells.
export function installM18(world, {position = [0, 0, 0], rotation = [0, 0, 0, 1], ...options} = {}) {
  const p = {...nominal, ...options};
  const [x, y, z, w] = rotation;
  const orient = (d) => d.setTranslation(...position).setRotation({x, y, z, w});
  const fixed = world.createRigidBody(orient(R.RigidBodyDesc.fixed()));
  const tray = world.createRigidBody(
    orient(
      R.RigidBodyDesc.dynamic().setCanSleep(false).setAngularDamping(p.damping).setCcdEnabled(true),
    ),
  );
  const geometry = [];
  function box(owner, c, h, a = 0, mass = 0) {
    const d = R.ColliderDesc.cuboid(...h.map((v) => v * pitch))
      .setTranslation(...c.map((v) => v * pitch))
      .setRotation(rot(a))
      .setFriction(p.friction)
      .setRestitution(0);
    if (mass) d.setMass(mass);
    world.createCollider(d, owner);
    geometry.push({center: c, half: h, angle: a, moving: owner === tray});
  }
  const profile = trayProfile(p);
  if (p.smooth) {
    // Same profile; adjacent segments now share exact edges instead of overlapping boxes.
    const vertices = [],
      indices = [];
    for (const [x, y, w] of profile) vertices.push(x, y + 0.39, -w, x, y, -w, x, y, w, x, y + 0.39, w);
    for (let i = 0; i < profile.length - 1; i++)
      for (let j = 0; j < 3; j++) {
        const a = 4 * i + j,
          b = a + 4;
        indices.push(a + 1, b, a, b + 1, b, a + 1);
      }
    const mesh = R.ColliderDesc.trimesh(
      new Float32Array(vertices.map((x) => x * pitch)),
      new Uint32Array(indices),
      R.TriMeshFlags.FIX_INTERNAL_EDGES,
    )
      .setMass(0)
      .setFriction(p.friction)
      .setRestitution(0);
    world.createCollider(mesh, tray);
    geometry.push({moving: true, vertices, indices});
  }
  for (let i = 0; i < profile.length - 1; i++) {
    const [x, y, w] = profile[i],
      [X, Y, W] = profile[i + 1],
      angle = Math.atan2(Y - y, X - x),
      length = Math.hypot(X - x, Y - y);
    if (!p.smooth)
      box(
        tray,
        [(x + X) / 2, (y + Y) / 2 - 0.035, 0],
        [length / 2 + 0.008, 0.035, (w + W) / 2],
        angle,
        0.00004,
      );
    if (!p.smooth)
      for (const s of [-1, 1])
        box(
          tray,
          [(x + X) / 2, (y + Y) / 2 + 0.19, (s * (w + W)) / 2],
          [length / 2 + 0.016, 0.2, 0.035],
          angle,
          0.00004,
        );
    if (p.smooth)
      for (const [cx, cy, cz] of [
        [(x + X) / 2, (y + Y) / 2 - 0.035, 0],
        ...[-1, 1].map((s) => [(x + X) / 2, (y + Y) / 2 + 0.19, (s * (w + W)) / 2]),
      ])
        world.createCollider(
          R.ColliderDesc.ball(0.03 * pitch)
            .setTranslation(cx * pitch, cy * pitch, cz * pitch)
            .setSensor(true)
            .setMass(0.00004),
          tray,
        );
  }
  // The effective center of mass models the unknown empty tray balance.
  // It is fixed to the tray, never changed between arrivals.
  world.createCollider(
    R.ColliderDesc.ball(0.04 * pitch)
      .setTranslation(-p.offset * pitch, p.balanceY * pitch, 0)
      .setSensor(true)
      .setMass(p.balance * 0.002),
    tray,
  );
  const j = world.createImpulseJoint(
    R.JointData.revolute({x: 0, y: 0, z: 0}, {x: 0, y: 0, z: 0}, {x: 0, y: 0, z: 1}),
    fixed,
    tray,
    true,
  );
  j.setLimits(-p.tilt, 0);
  const end = [4, p.receiverY - p.receiverDrop, 0];
  if (p.receiver && !p.omitReceiver) {
    // A T-08-family descending receiver hypothesis, separate from the tray.
    // Its endpoint is the test outlet; only a real crossing of that endpoint counts.
    const a = [0.05, p.receiverY, 0],
      b = end,
      dx = b[0] - a[0],
      dy = b[1] - a[1],
      ang = Math.atan2(dy, dx),
      L = Math.hypot(dx, dy);
    box(
      fixed,
      [(a[0] + b[0]) / 2, (a[1] + b[1]) / 2 - 0.035, 0],
      [L / 2, 0.035, p.receiverWidth / 2],
      ang,
    );
    for (const sign of [-1, 1])
      box(
        fixed,
        [(a[0] + b[0]) / 2, (a[1] + b[1]) / 2 + 0.35, (sign * p.receiverWidth) / 2],
        [L / 2, 0.35, 0.04],
        ang,
      );
  }
  const angle = () => {
    const q = tray.rotation();
    const a =
      2 * Math.atan2(w * q.z - z * q.w - x * q.y + y * q.x, w * q.w + x * q.x + y * q.y + z * q.z);
    return a > Math.PI ? a - 2 * Math.PI : a < -Math.PI ? a + 2 * Math.PI : a;
  };
  const angularVelocity = () => {
    const v = tray.angvel();
    return 2 * (x * z + w * y) * v.x + 2 * (y * z - w * x) * v.y + (1 - 2 * (x * x + y * y)) * v.z;
  };
  const port = {in: [-1, p.dropHeight, 0], out: p.receiver && !p.omitReceiver ? end : null};
  return {tray, fixed, geometry, p, angle, angularVelocity, port};
}

export async function createM18(options = {}) {
  await initRapier();
  const world = new R.World({x: 0, y: -9.81, z: 0});
  world.timestep = DT;
  world.integrationParameters.lengthUnit = 0.1;
  world.numSolverIterations = 12;
  const {p, geometry, tray, fixed, angle, angularVelocity, port} = installM18(world, options);
  const balls = [],
    events = [];
  let tick = 0;
  const position = (b) => {
    const q = b.translation();
    return [q.x / pitch, q.y / pitch, q.z / pitch];
  };
  const state = (b) => ({
    velocityMps: [...Object.values(b.linvel())],
    spinRadPerSecond: [...Object.values(b.angvel())],
    orientation: {...b.rotation()},
  });

  function drop(type = 'ordinary', offset = 0) {
    const b = world.createRigidBody(
      R.RigidBodyDesc.dynamic()
        .setCanSleep(false)
        .setTranslation(port.in[0] * pitch, port.in[1] * pitch, offset * pitch)
        .setCcdEnabled(true),
    );
    const ball = world.createCollider(
      R.ColliderDesc.ball((p.marbleRadius ?? radius) * pitch)
        .setMass(0.002 * (type === 'metal' ? 2 : 1))
        .setFriction(p.friction)
        .setRestitution(0),
      b,
    );
    balls.push({id: balls.length, type, b, ball, exit: null});
    events.push({kind: 'arrival', id: balls.length - 1, tick});
  }
  function step() {
    world.step();
    tick++;
    for (const item of balls) {
      if (!item.b || item.exit) continue;
      if (p.requireContact && !item.contact)
        world.contactPairsWith(item.ball, (other) => {
          if (other.parent()?.handle === fixed.handle)
            world.contactPair(item.ball, other, (m) => {
              for (let i = 0; i < m.numContacts(); i++) if (m.contactImpulse(i) > 0) item.contact = tick;
            });
        });
      const q = position(item.b);
      if (p.receiver ? q[0] > 4 : q[1] < -1.65) {
        item.exit = {
          tick,
          position: q,
          ...state(item.b),
          correct: p.receiver
            ? q[1] > p.receiverY - p.receiverDrop - 0.2 &&
              q[1] < p.receiverY - p.receiverDrop + 0.55 &&
              Math.abs(q[2]) < p.receiverWidth / 2
            : q[0] > 0.15 && q[0] < 3 && Math.abs(q[2]) < 0.75,
        };
        if (p.requireContact) {
          item.exit.receiverTick = item.contact ?? null;
          item.exit.correct = !!item.contact && item.exit.velocityMps[0] > 0 && item.exit.correct;
        }
        events.push({kind: 'release', id: item.id, ...item.exit});
      }
      if (!item.exit && q[1] < -5) {
        item.exit = {tick, position: q, ...state(item.b), correct: false};
        events.push({kind: 'escape', id: item.id, ...item.exit});
      }
    }
  }
  return {
    p,
    geometry,
    port,
    drop,
    step,
    get trayPose() {
      return {position: position(tray), rotation: Object.values(tray.rotation())};
    },
    get tick() {
      return tick;
    },
    get angle() {
      return angle();
    },
    get angularVelocity() {
      return angularVelocity();
    },
    get balls() {
      return balls.map(({id, type, b, exit}) => ({id, type, position: b ? position(b) : null, physical: b ? state(b) : null, exit}));
    },
    get events() {
      return events.slice();
    },
    clearExited() {
      for (const item of balls)
        if (item.b && item.exit?.correct) {
          world.removeRigidBody(item.b);
          item.b = null;
        }
    },
    dispose() {
      world.free();
    },
  };
}
