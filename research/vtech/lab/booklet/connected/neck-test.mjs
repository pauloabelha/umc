// Check the installed merge3 / M-18 interface, in metres. These are
// ideal rigid hinge and contact-shell clearances. They say nothing about
// housing fit, tolerances, dynamic capture or a sphere pinched under load.
import assert from 'node:assert/strict';
import R from '@dimforge/rapier3d-compat';
import {Vector3} from 'three';
import {buildBoard} from './board.mjs';
import {radius} from '../shared-physics/components.mjs';
import {PITCH} from '../../m56/catalog.mjs';

const v = (p) => new Vector3(p.x, p.y, p.z);
const mm = (m) => Number((1000 * m).toFixed(4));
const ball = radius * PITCH;

function check(world, {id, station: {b, m3}, offset}, throat) {
  const tray = b.mover;
  const pivot = v(tray.translation());
  const expected = new Vector3(...m3.neck).multiplyScalar(PITCH).add(new Vector3(...offset));
  let bowl, joint;
  world.forEachCollider((c) => {
    if (c.shapeType() !== R.ShapeType.TriMesh) return;
    const origin = v(c.parent().translation()).add(v(c.translationWrtParent()));
    if (origin.distanceTo(expected) > 1e-6) return;
    assert(
      !bowl && c.parent().isFixed() && c.rotationWrtParent().w === 1 && c.parent().rotation().w === 1,
    );
    bowl = {origin, vertices: c.vertices(), indices: c.indices()};
  });
  world.impulseJoints.forEach((j) => {
    if (j.body2().handle === tray.handle) joint = j;
  });
  assert(bowl && joint && joint.limitsEnabled() && v(joint.anchor2()).length() === 0);
  assert.equal(tray.rotation().w, 1);
  const lo = joint.limitsMin(),
    hi = joint.limitsMax();
  assert(lo < 0 && lo > -Math.PI && hi === 0);

  // Each tray box reaches its extremal Y at a vertex. Rotating a corner
  // (x,y) gives x sin(t) + y cos(t). Evaluate both stops and every maximum
  // in the hinge interval. A complete revolution is a second, looser bound.
  let top = -Infinity,
    orbit = 0;
  for (let i = 0; i < tray.numColliders(); i++) {
    const c = tray.collider(i);
    if (c.isSensor()) continue;
    assert.equal(c.shapeType(), R.ShapeType.Cuboid);
    const h = v(c.halfExtents());
    for (let k = 0; k < 8; k++) {
      const {x, y} = h
        .clone()
        .multiply(new Vector3(k & 1 ? 1 : -1, k & 2 ? 1 : -1, k & 4 ? 1 : -1))
        .applyQuaternion(c.rotationWrtParent())
        .add(v(c.translationWrtParent()));
      orbit = Math.max(orbit, Math.hypot(x, y));
      for (const t of [lo, hi, Math.atan2(x, y)])
        if (t >= lo && t <= hi) top = Math.max(top, x * Math.sin(t) + y * Math.cos(t));
    }
  }

  // The lip and the body above it are concentric octagons. The transverse
  // semiaxis is a vertex radius before rotating by pi/8. The actual flat-
  // to-flat width is smaller. Check all installed rings against a centered
  // vertical cylinder, including the horizontal offset from the tray pivot.
  const bottom = Math.min(...bowl.vertices.filter((_, i) => i % 3 === 1));
  const reach = bowl.origin.clone().sub(pivot);
  const height = reach.y + bottom;
  assert(height > orbit && height - top > 0.0049);
  assert(Math.abs(reach.x + 0.01) < 1e-6 && Math.abs(reach.z) < 1e-6);
  const ct = Math.cos(Math.PI / 8);
  const major = throat.bore ?? 0.023,
    minor = throat.bore ?? throat;
  const width = major * ct,
    depth = minor * ct;
  const normals = Array.from({length: 8}, (_, i) => [
    Math.cos((i * Math.PI) / 4) / major,
    Math.sin((i * Math.PI) / 4) / minor,
  ]);
  const points = [];
  for (let i = 0; i < bowl.vertices.length; i += 3)
    points.push(new Vector3().fromArray(bowl.vertices, i));
  // Each triangle must lie entirely beyond one face of the inscribed
  // octagonal prism. Merely clearing its vertices could miss an obstruction.
  for (let i = 0; i < bowl.indices.length; i += 3) {
    const face = [0, 1, 2].map((j) => points[bowl.indices[i + j]]);
    assert(normals.some(([a, b]) => face.every(({x, z}) => a * x + b * z >= ct - 1e-6)));
  }
  // Check the opposing flats at the lip, not just the nominal radii.
  const lip = points.filter((p) => p.y === bottom);
  for (const [axis, extent] of [
    ['x', width],
    ['z', depth],
  ])
    for (const side of [-1, 1]) {
      assert.equal(lip.filter((p) => Math.abs(p[axis] - side * extent) < 1e-6).length, 2);
    }
  assert(depth > ball);
  return {
    id,
    ...(throat.bore ? {boreMM: mm(major)} : {throatMM: mm(minor)}),
    openingMM: [mm(2 * width), mm(2 * depth)],
    centerMM: [mm(reach.x), mm(height), mm(reach.z)],
    radialMarginMM: mm(depth - ball),
    trayGapMM: mm(height - top),
    fullTurnGapMM: mm(height - orbit),
  };
}
for (const throat of [
  ...[15, 16, 17, 18, 19, 19.5, 20, 20.5, 21].map((n) => n / 1000),
  ...[13, 14, 15, 16].map((n) => ({bore: n / 1000})),
]) {
  const rig = await buildBoard(0, {
    throat,
    onInstall(world, {rooms}) {
      assert.equal(rooms.length, 2);
      for (const room of rooms) console.log(JSON.stringify(check(world, room, throat)));
    },
  });
  rig.dispose();
}
