import R from '@dimforge/rapier3d-compat';
await R.init();

const radians = degrees => degrees * Math.PI / 180;
const reach = .007;
const radius = .0015;
const phase = radians(-40);
const fullAngle = radians(80);
const minimumAngle = radians(75);
const pinAt = angle => ({
  y: -reach * Math.sin(phase + angle),
  z: reach * Math.cos(phase + angle),
});
const mounted = process.argv.includes('--mounted');
const driveSpeed = .020;
const travel = mounted ? .009 : .020;
const hingeY = .032;
const hingeZ = -.012;
const slotZ = hingeZ + .0061;
const slotHalfZ = .003;
const slotHalfX = .004;
const halfWall = .001;
const slotTop = hingeY + pinAt(fullAngle).y + radius;
const slotBottom = slotTop - (2 * radius + .0002);
const edgeRequirement = .0002;
const overlapLimit = .00025;
const hold = t => t >= 1.25 && t <= 1.5;
const offset = t => t < 1 ? Math.min(travel, driveSpeed * (1 - t))
  : t <= 1.5 ? 0 : Math.min(travel, driveSpeed * (t - 1.5));
const geometry = {
  momentArm: reach * Math.cos(Math.abs(phase)),
  travelMargin: pinAt(minimumAngle).y - pinAt(fullAngle).y,
  minZEdge: Math.min(
    hingeZ + pinAt(0).z - (slotZ - slotHalfZ),
    (slotZ + slotHalfZ) - (hingeZ + reach),
  ) - radius,
};
if (geometry.momentArm < .005 || geometry.travelMargin <= overlapLimit ||
    geometry.minZEdge < edgeRequirement) {
  throw new Error(JSON.stringify(geometry));
}

function box(world, parent, center, half, density = 65, sensor = false) {
  const desc = R.ColliderDesc.cuboid(half.x, half.y, half.z)
    .setTranslation(center.x, center.y, center.z)
    .setDensity(density).setFriction(.15).setSensor(sensor);
  return { collider: world.createCollider(desc, parent), half };
}

function signedGap(point, { collider, half }) {
  const center = collider.translation();
  const q = ['x', 'y', 'z'].map(k => Math.abs(point[k] - center[k]) - half[k]);
  return Math.hypot(...q.map(v => Math.max(0, v))) + Math.min(0, Math.max(...q)) - radius;
}

function measureContact(world, part, pin) {
  let impulse = 0;
  let vertical = 0;
  world.contactPair(part.collider, pin, manifold => {
    for (let i = 0; i < manifold.numContacts(); i++) {
      const magnitude = manifold.contactImpulse(i);
      impulse += magnitude;
      vertical += magnitude * Math.abs(manifold.normal().y);
    }
  });
  return { impulse, vertical };
}

function run(hz, cut) {
  const world = new R.World({x:0,y:-9.81,z:0});
  world.timestep = 1 / hz;
  world.integrationParameters.lengthUnit = .06;
  try {
    const frame = world.createRigidBody(R.RigidBodyDesc.fixed().setTranslation(0, hingeY, hingeZ));
    const gate = world.createRigidBody(
      R.RigidBodyDesc.dynamic().setCanSleep(false).setTranslation(0, hingeY, hingeZ),
    );
    box(world, gate, {x:0,y:-.014,z:0}, {x:.018,y:.014,z:.0013});
    box(world, gate, {x:0,y:0,z:0}, {x:.057,y:.001,z:.001}, 30);
    const carriage = world.createRigidBody(
      R.RigidBodyDesc.kinematicPositionBased().setTranslation(0, travel, 0),
    );
    const pairs = [-.055, .055].map(x => {
      const p = pinAt(0);
      const pin = world.createCollider(R.ColliderDesc.ball(radius)
        .setTranslation(x, p.y, p.z).setDensity(32.5).setFriction(.15), gate);
      const face = y => box(world, carriage, {x,y,z:slotZ},
        {x:slotHalfX,y:halfWall,z:slotHalfZ}, 65, cut);
      const upper = face(slotTop + halfWall);
      const lower = face(slotBottom - halfWall);
      const spine = box(world, carriage,
        {x:x + Math.sign(x) * (slotHalfX + halfWall),y:(slotTop + slotBottom) / 2,z:slotZ},
        {x:halfWall,y:(slotTop - slotBottom) / 2 + 2 * halfWall,z:slotHalfZ},65,cut);
      return {pin,upper,lower,spine};
    });
    const spring = world.createImpulseJoint(R.JointData.revolute(
      {x:0,y:0,z:0}, {x:0,y:0,z:0}, {x:1,y:0,z:0},
    ), frame, gate, true);
    spring.setLimits(0, 1.45);
    spring.configureMotorModel(R.MotorModel.AccelerationBased);
    spring.configureMotorPosition(0, 1100, 35);
    let angle = 0, maxAngle = 0, minHold = Infinity, minGap = Infinity;
    let minEdge = Infinity, maxImpulse = 0, heldUpperImpulse = 0;
    let holdRetained = true, anyEdge = Infinity, anyGap = Infinity, alwaysRetained = true;
    const samples = [];
    for (let i = 1; i <= 3 * hz; i++) {
      const t = i / hz;
      carriage.setNextKinematicTranslation({x:0,y:offset(t),z:0});
      world.step();
      const q = gate.rotation();
      angle = 2 * Math.atan2(q.x, q.w);
      maxAngle = Math.max(maxAngle, Math.abs(angle));
      const readings = pairs.map(({pin, upper, lower, spine}) => {
        const point = pin.translation();
        const p = upper.collider.translation();
        const low = lower.collider.translation();
        const edge = Math.min(slotHalfX - Math.abs(p.x - point.x),
          slotHalfZ - Math.abs(p.z - point.z)) - radius;
        const retained = point.y <= p.y - halfWall && point.y >= low.y + halfWall;
        const parts = [upper,lower,spine];
        const contacts = parts.map(part => measureContact(world, part, pin));
        const gap = Math.min(...parts.map(part => signedGap(point, part)));
        const impulse = contacts.reduce((sum, c) => sum + c.impulse, 0);
        maxImpulse = Math.max(maxImpulse, impulse);
        anyEdge = Math.min(anyEdge, edge);
        anyGap = Math.min(anyGap, gap);
        alwaysRetained &&= retained;
        return {point,edge,retained,gap,impulse,upperImpulse:contacts[0].vertical};
      });
      if (hold(t)) {
        minHold = Math.min(minHold, angle);
        for (const r of readings) {
          minGap = Math.min(minGap,r.gap);
          minEdge = Math.min(minEdge,r.edge);
          holdRetained &&= r.retained;
          heldUpperImpulse = Math.max(heldUpperImpulse,r.upperImpulse);
        }
      }
      if (i % (hz / 20) === 0) samples.push({t,angle,readings});
    }
    const passed = cut ? maxAngle <= radians(5) && maxImpulse === 0
      : minHold >= minimumAngle && minGap >= -overlapLimit &&
        minEdge >= edgeRequirement && holdRetained && heldUpperImpulse > 1e-7 &&
        Math.abs(angle) <= radians(5) &&
        (!mounted || alwaysRetained && anyGap >= -overlapLimit && anyEdge >= edgeRequirement);
    return {hz,cut,passed,angle,maxAngle,minHold,minGap,minEdge,holdRetained,anyEdge,
      maxImpulse,heldUpperImpulse,anyGap,alwaysRetained,samples};
  } finally { world.free(); }
}
const runs = [960,1920].flatMap(hz => [false,true].map(cut => run(hz,cut)));
console.log(JSON.stringify({geometry,runs},null,2));
