// Render-only shells. Lengths are in 40 mm model cells. No part here
// supplies a surface, sensor or control input to the physics world.
import * as T from 'three';
import {RoundedBoxGeometry} from 'three/addons/geometries/RoundedBoxGeometry.js';
import {plastic, withUV} from '../appearance/plastic.mjs';
import {buildDisplay} from '../part-view.mjs';
import {colors} from '../../m56/catalog.mjs';
import {buildPartViews} from '../../m56/part-appearance.mjs';

function add(group, geometry, material, position = [0, 0, 0]) {
  const mesh = new T.Mesh(geometry, material);
  mesh.position.set(...position);
  group.add(mesh);
  return mesh;
}
function rounded(size, radius = 0.03) {
  return new RoundedBoxGeometry(...size, 2, Math.min(radius, ...size.map((x) => x / 3)));
}
function lip(group, points, radius, material, closed = false) {
  const path = new T.CatmullRomCurve3(points, closed, 'catmullrom', closed ? 0.06 : 0.45);
  add(group, new T.TubeGeometry(path, points.length * 5, radius, 8, closed), material);
}

// The two slots, rolled edges and tabs follow T-08 on the 5036 and
// 5194 inventory sheets. The candidate's contact bed is continuous.
function ramp(actual) {
  const skin = new T.Group(),
    enamel = plastic(colors.red);
  // Every channel segment has its own floor and two walls, including
  // the uphill extension of merge3.left. Keep the individual poses.
  const pieces = actual.children;
  if (pieces.length % 3) throw Error('Incomplete T-08 channel');
  for (let i = 0; i < pieces.length; i += 3) rampSegment(skin, enamel, pieces.slice(i, i + 3));
  return skin;
}
function rampSegment(skin, enamel, [floor, ...walls]) {
  const {width: length, height: t, depth: w} = floor.geometry.parameters;
  const base = new T.Shape();
  const x = length / 2,
    z = w / 2;
  base.moveTo(-x, -z);
  base.lineTo(x, -z);
  base.lineTo(x, z);
  base.lineTo(-x, z);
  base.closePath();
  for (const sign of [-1, 1]) {
    const center = sign * x * 0.48,
      r = Math.min(w * 0.105, length * 0.08),
      a = center - length * 0.125,
      b = center + length * 0.125;
    const slot = new T.Path();
    slot.absarc(a, 0, r, Math.PI / 2, 1.5 * Math.PI, false);
    slot.absarc(b, 0, r, -Math.PI / 2, Math.PI / 2, false);
    slot.closePath();
    base.holes.push(slot);
  }
  const bevel = 0.014;
  const geometry = new T.ExtrudeGeometry(base, {
    depth: t - 2 * bevel,
    bevelThickness: bevel,
    bevelSize: bevel,
    bevelSegments: 2,
    curveSegments: 6,
  })
    .rotateX(-Math.PI / 2)
    .translate(0, bevel - t / 2, 0);
  const bed = add(skin, geometry, enamel, floor.position.toArray());
  bed.quaternion.copy(floor.quaternion);
  for (const wall of walls) {
    const {width, height, depth} = wall.geometry.parameters;
    const side = add(skin, rounded([width, height, depth]), enamel, wall.position.toArray());
    side.quaternion.copy(wall.quaternion);
    add(side, rounded([width, 0.075, depth + 0.045]), enamel, [0, height / 2 - 0.028, 0]);
    for (const end of [-1, 1])
      add(side, rounded([0.135, 0.145, depth + 0.105]), enamel, [
        end * (width / 2 - 0.105),
        -0.29 * height,
        0,
      ]);
  }
}

// The octagonal body, throat and aperture stay on the M-03 mesh. Read
// the two outer rim rings from m03CollectorModel rather than fitting a cone.
function collector(actual) {
  const skin = new T.Group(),
    material = plastic(colors.green, {side: T.DoubleSide});
  const bowl = actual.children[0],
    p = bowl.geometry.attributes.position;
  const flat = bowl.geometry.toNonIndexed();
  flat.computeVertexNormals();
  const body = add(skin, withUV(flat), material);
  flat.dispose();
  body.position.copy(bowl.position);
  body.quaternion.copy(bowl.quaternion);
  const rim = Array.from({length: 8}, (_, i) =>
    new T.Vector3()
      .fromBufferAttribute(p, i)
      .lerp(new T.Vector3().fromBufferAttribute(p, p.count - 8 + i), 0.5),
  );
  lip(body, rim, 0.065, material, true);
  for (let i = 1; i < 8; i += 2) {
    const mid = rim[i].clone().lerp(rim[(i + 1) % 8], 0.5);
    const ear = add(body, rounded([0.17, 0.145, 0.16]), material, mid.toArray());
    ear.rotation.y = Math.atan2(mid.x, mid.z);
    ear.translateZ(0.097);
    ear.translateY(-0.135);
  }
  return skin;
}

// Loft the widening M-18 scoop through the existing trayProfile. Each
// cross section has a thin floor, two raised sides and an open top.
function scoop(profile) {
  const skin = new T.Group(),
    green = plastic(colors.green, {side: T.DoubleSide});
  const points = new T.CatmullRomCurve3(profile.map((p) => new T.Vector3(...p))).getPoints(30);
  const vertices = [],
    indices = [];
  for (const [i, {x, y, z: w}] of points.entries()) {
    for (const [z, h] of [
      [-w - 0.035, 0.39],
      [-w + 0.035, 0.39],
      [-w + 0.035, 0],
      [w - 0.035, 0],
      [w - 0.035, 0.39],
      [w + 0.035, 0.39],
      [w + 0.035, -0.07],
      [-w - 0.035, -0.07],
    ])
      vertices.push(x, y + h, z);
    if (i > 0)
      for (let j = 0; j < 8; j++) {
        const a = (i - 1) * 8 + j,
          b = (i - 1) * 8 + ((j + 1) % 8);
        indices.push(a, b, b + 8, a, b + 8, a + 8);
      }
  }
  const surface = new T.BufferGeometry();
  surface.setAttribute('position', new T.Float32BufferAttribute(vertices, 3));
  surface.setIndex(indices);
  const flat = surface.toNonIndexed();
  surface.dispose();
  flat.computeVertexNormals();
  add(skin, withUV(flat), green);
  flat.dispose();
  for (const sign of [-1, 1]) {
    lip(
      skin,
      profile.map(([x, y, w]) => new T.Vector3(x, y + 0.39, sign * w)),
      0.047,
      green,
    );
    const [x, y, w] = sign < 0 ? profile[0] : profile.at(-1);
    add(skin, rounded([0.055, 0.07, 2 * w + 0.06]), green, [x, y - 0.035, 0]);
    for (const side of [-1, 1]) add(skin, rounded([0.055, 0.45, 0.075]), green, [x, y + 0.16, side * w]);
  }
  return skin;
}

// The 5194 inventory shows a yellow saddle with a scalloped foot.
// Frame dimensions are visual estimates around the actual fixed axis.
// Keep the cheeks outside the widest swept wall. The back bridge lies
// under the sweep, behind the free fall into the separate T-08 receiver.
export function trayPivot() {
  const pivot = new T.Group(),
    yellow = plastic(colors.yellow),
    axle = plastic(0xe79d12),
    pin = plastic(colors.green);
  const cheek = new T.Shape();
  cheek.moveTo(-0.51, -1.56);
  cheek.lineTo(-0.3, -0.08);
  cheek.quadraticCurveTo(-0.27, 0.245, 0, 0.245);
  cheek.quadraticCurveTo(0.27, 0.245, 0.3, -0.08);
  cheek.lineTo(0.46, -1.56);
  cheek.lineTo(0.3, -1.56);
  cheek.bezierCurveTo(0.3, -1.12, -0.35, -1.12, -0.35, -1.56);
  cheek.closePath();
  const web = new T.Path();
  web.moveTo(-0.185, -0.92);
  web.lineTo(-0.13, -0.48);
  web.quadraticCurveTo(0, -0.33, 0.13, -0.48);
  web.lineTo(0.185, -0.92);
  web.closePath();
  cheek.holes.push(web);
  const wall = new T.ExtrudeGeometry(cheek, {
    depth: 0.1,
    curveSegments: 12,
    bevelSegments: 3,
    bevelThickness: 0.025,
    bevelSize: 0.025,
  });
  for (const side of [-1, 1]) {
    add(pivot, wall, yellow, [0, 0, side * 0.76 - 0.05]);
    // The pins meet the outside of the rotating green tray at its axle.
    for (const [r, h, z, material] of [
      [0.225, 0.205, 0.755, axle],
      [0.18, 0.235, 0.755, yellow],
      [0.109, 0.4, 0.715, pin],
      [0.063, 0.019, 0.92, axle],
    ])
      add(pivot, new T.CylinderGeometry(r, r, h, 40), material, [0, 0, side * z]).rotation.x =
        Math.PI / 2;
    add(pivot, rounded([0.73, 0.1, 0.205]), yellow, [-0.02, -1.095, side * 0.76]);
  }
  add(pivot, rounded([0.22, 0.15, 1.57]), yellow, [-0.43, -1.4, 0]);
  return pivot;
}

function separator(shapes) {
  // Reuse the M-56 lab's recipe for the molded clips, ribs and stitched
  // channels. We already have the collider meshes, so avoid duplicating them.
  const {parts} = buildPartViews(shapes.map((s) => ({...s, physical: false})));
  const materials = new Map();
  parts.traverse((mesh) => {
    if (!mesh.isMesh) return;
    const old = mesh.material;
    if (!materials.has(old)) {
      // Keep the translucent buckles and printed rail markings when
      // applying the booklet's clearcoat to the shared lab shell.
      const {side, opacity, transparent, depthWrite, roughness, map} = old;
      materials.set(old, plastic(old.color, {side, opacity, transparent, depthWrite, roughness, map}));
      old.dispose();
    }
    mesh.material = materials.get(old);
    const geometry = mesh.geometry;
    mesh.geometry = withUV(geometry);
    if (geometry !== mesh.geometry) geometry.dispose();
  });
  return parts;
}

// The M-08 already owns its rocker, rails and bowl in SI units. Nest
// that display intact, scaling only its parent into this view's 40 mm cells.
function rockerDisplay(id, {bodies, origin, entry}) {
  const bowl = bodies.find((body) => body.id.endsWith('/bowl'));
  const localEntry = entry.map((v, i) => v - origin[i]);
  const neck = bowl ? [0, bowl.shape.vertices[1], 0] : localEntry;
  const display = buildDisplay({
    parts: [
      {id, kind: 'M-08 Bit', ports: {in: neck}},
      ...(bowl ? [{id: id + '-bowl', kind: 'M-08 funnel'}] : []),
    ],
    entry: localEntry,
    bodies: bodies.map((body) => ({...body, owner: body.id.split('/')[0]})),
  });
  const arm = display.bodies.get(id + '/rocker');
  display.world.scale.setScalar(1 / 0.04);
  display.world.position.fromArray(origin).divideScalar(0.04);
  return {
    world: display.world,
    show: display.show,
    pose(q) {
      arm.quaternion.fromArray(q.rotation);
      if (q.position)
        arm.position
          .fromArray(q.position)
          .multiplyScalar(0.04)
          .sub(new T.Vector3(...origin));
    },
  };
}

// Each physical part supplies the shell, optional pivot or an entire
// articulated display. Neither the camera nor the scene selects a part.
const molded = {parts: (_, profile) => separator(profile)};
const skins = {
  'T-08': {parts: ramp},
  'M-03': {parts: collector},
  'M-18': {parts: (_, profile) => scoop(profile), pivot: trayPivot},
  'M-56': molded,
  'B-01': molded,
  'T-17': molded,
  'M-08': {articulated: rockerDisplay},
};

export function appearance(kind) {
  if (!Object.hasOwn(skins, kind)) throw Error('Unknown display part ' + kind);
  return skins[kind];
}

export function partSkin(kind, actual, profile) {
  return appearance(kind).parts(actual, profile);
}
