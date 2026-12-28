// Render-only shells. Lengths are in 40 mm model cells. No part here
// supplies a surface, sensor or control input to the physics world.
import * as T from 'three';
import {RoundedBoxGeometry} from 'three/addons/geometries/RoundedBoxGeometry.js';
import {plastic, withUV} from '../appearance/plastic.mjs';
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
  const [floor, ...walls] = actual.children;
  const {width: length, height: t, depth: w} = floor.geometry.parameters;
  const skin = new T.Group(),
    enamel = plastic(colors.red);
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
      r = w * 0.105,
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
  return skin;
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

// Two exposed yellow cheeks at the fixed revolute axis. Their centers
// stay still while the scoop rotates, as in the lab's M-18 hinge sketch.
export function trayPivot() {
  const pivot = new T.Group(),
    yellow = plastic(colors.yellow);
  for (const side of [-1, 1]) {
    add(pivot, rounded([0.69, 0.44, 0.125], 0.065), yellow, [0, -0.16, side * 0.67]);
    for (const sign of [-1, 1])
      add(pivot, rounded([0.125, 0.18, 0.125]), yellow, [sign * 0.28, -0.43, side * 0.67]);
    add(pivot, new T.CylinderGeometry(0.225, 0.225, 0.225, 32), yellow, [
      0,
      0,
      side * 0.6575,
    ]).rotation.x = Math.PI / 2;
    add(pivot, new T.CylinderGeometry(0.104, 0.104, 0.2, 32), yellow, [0, 0, side * 0.68]).rotation.x =
      Math.PI / 2;
  }
  return pivot;
}

function separator(shapes) {
  // Reuse the M-56 lab's recipe for the molded clips, ribs and stitched
  // channels. We already have the collider meshes, so avoid duplicating them.
  const {parts} = buildPartViews(shapes.map((s) => ({...s, physical: false})));
  const gutters = [];
  parts.traverse((mesh) => {
    if (!mesh.isMesh) return;
    const old = mesh.material;
    mesh.material = plastic(old.color, {side: old.side});
    old.dispose();
    const geometry = mesh.geometry;
    mesh.geometry = withUV(geometry);
    if (geometry !== mesh.geometry) {
      // Keep the floor and walls distinct at the folds of each U profile.
      mesh.geometry.computeVertexNormals();
      const p = geometry.attributes.position;
      for (const edge of [1, 4]) {
        const path = [];
        for (let i = edge; i < p.count; i += 8) path.push(new T.Vector3().fromBufferAttribute(p, i));
        gutters.push({path, material: mesh.material});
      }
      geometry.dispose();
    }
  });
  for (const {path, material} of gutters) lip(parts, path, 0.038, material);
  return parts;
}

export function partSkin(kind, actual, profile) {
  switch (kind) {
    case 'T-08':
      return ramp(actual);
    case 'M-03':
      return collector(actual);
    case 'M-18':
      return scoop(profile);
    case 'M-56':
    case 'B-01':
    case 'T-17':
      return separator(profile);
    default:
      throw Error('Unknown display part ' + kind);
  }
}
