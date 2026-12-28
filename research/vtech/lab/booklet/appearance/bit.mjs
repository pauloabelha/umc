// Exterior of the XL100E M-08 (inventory p. 2), adapted from the earlier
// photo-based booklet housing. Everything is local to an existing body.
// No added supports, physics, animation or second rocker.
import * as T from 'three';
import {RoundedBoxGeometry} from 'three/addons/geometries/RoundedBoxGeometry.js';
import {chutePoints} from '../m08/dynamics.mjs';
import {u} from '../m08/assembly.mjs';
import {plastic} from './plastic.mjs';

const yellow = '#ffbd0c',
  green = '#83c839',
  blue = '#174db4';
const mesh = (group, geometry, color, x = 0, y = 0, z = 0, options = {}) => {
  const part = new T.Mesh(geometry, plastic(color, options));
  part.position.set(x, y, z);
  group.add(part);
  return part;
};
function block(group, size, position, color, r = 0.035) {
  return mesh(group, new RoundedBoxGeometry(...size, 2, r), color, ...position);
}

// Printed grille and trim, drawn once. The colours are static, never
// indicators of the next outlet. These are original approximations.
function print(kind) {
  if (typeof document === 'undefined') return null;
  const canvas = document.createElement('canvas');
  canvas.width = 512;
  canvas.height = kind === 'grille' ? 256 : 64;
  const c = canvas.getContext('2d');
  if (kind === 'grille') {
    const band = c.createLinearGradient(0, 0, 512, 0);
    for (const [at, color] of [
      [0, '#2683ec'],
      [0.33, '#0fbdee'],
      [0.5, '#6ddcbe'],
      [0.76, '#fdc32a'],
      [1, '#ec473b'],
    ])
      band.addColorStop(at, color);
    c.fillStyle = band;
    c.fillRect(0, 0, 512, 256);
    c.fillStyle = '#293457bb';
    for (let i = 0; i < 24; i++)
      for (let j = 0; j < 47; j++) {
        c.beginPath();
        c.arc(11 * j + (i % 2) * 5.5, 11 * i, 3.9, 0, Math.PI * 2);
        c.fill();
      }
  } else {
    c.fillStyle = '#205335';
    c.fillRect(0, 0, 512, 64);
    c.fillStyle = '#ffcf29';
    c.fillRect(40, 10, 432, 44);
    c.fillStyle = '#d74918';
    for (let i = -3; i <= 3; i++) {
      c.beginPath();
      for (let j = 0; j < 10; j++) {
        const a = (Math.PI * j) / 5,
          r = j % 2 ? 7 : 17;
        c.lineTo(256 + 44 * i + Math.sin(a) * r, 32 - Math.cos(a) * r);
      }
      c.fill();
    }
  }
  const map = new T.CanvasTexture(canvas);
  map.colorSpace = T.SRGBColorSpace;
  map.name = 'M-08 ' + kind;
  return map;
}
const grille = print('grille'),
  ribbon = print('ribbon');

function arch(w, h, r) {
  const s = new T.Shape();
  s.moveTo(-w / 2, 0);
  s.lineTo(w / 2, 0);
  s.lineTo(w / 2, h - r);
  s.quadraticCurveTo(w / 2, h, w / 2 - r, h);
  s.lineTo(-w / 2 + r, h);
  s.quadraticCurveTo(-w / 2, h, -w / 2, h - r);
  s.closePath();
  return s;
}
function molded(shape, depth, edge = 0.023) {
  return new T.ExtrudeGeometry(shape, {
    depth,
    curveSegments: 6,
    bevelThickness: edge,
    bevelSize: edge,
    bevelSegments: 2,
  });
}
function casework(group, front) {
  const sign = front ? 1 : -1;
  // Open arch at the foot of each outgoing chute.
  const s = new T.Shape();
  s.moveTo(-1.69, 0);
  for (const x of [-1.23, 1.23]) {
    s.lineTo(x - 0.31, 0);
    s.absarc(x, 0, 0.31, Math.PI, 0, true);
  }
  s.lineTo(1.69, 0);
  s.lineTo(1.69, 0.41);
  s.lineTo(-1.69, 0.41);
  s.closePath();
  mesh(group, molded(s, 0.36), yellow, 0, 1.77, front ? 0 : -0.36);
  mesh(group, molded(arch(1.46, 1.38, 0.43), 0.1, 0.047), yellow, 0, 1.83, front ? 0.34 : -0.44);
  block(group, [1.39, 0.52, 0.39], [0, 2.4, sign * 0.19], yellow);
  block(group, [1.13, 0.22, 0.205], [0, 3.34, sign * 0.29], yellow);
  if (!front) return;
  mesh(group, molded(arch(1.23, 0.57, 0.33), 0.04), '#fff8e5', 0, 2.52, 0.482);
  const lens = new T.ShapeGeometry(arch(1.17, 0.52, 0.31));
  const uv = lens.getAttribute('uv');
  for (let i = 0; i < uv.count; i++) uv.setXY(i, uv.getX(i) / 1.17 + 0.5, uv.getY(i) / 0.52);
  mesh(group, lens, grille ? 'white' : '#4bc4dc', 0, 2.55, 0.549, {map: grille, clearcoat: 0.85});
  block(group, [1.22, 0.46, 0.05], [0, 2.25, 0.492], '#c36822');
  block(group, [1.164, 0.407, 0.045], [0, 2.25, 0.515], '#ffdb65');
  for (const d of [-1, 1]) {
    const arrow = new T.Shape();
    arrow.moveTo(0.105 * d, 0);
    arrow.lineTo(-0.056 * d, 0.112);
    arrow.lineTo(-0.056 * d, -0.112);
    arrow.closePath();
    mesh(group, molded(arrow, 0.052, 0.018), '#ac4116', d * 0.342, 2.25, 0.54);
    mesh(group, molded(arrow, 0.021, 0.009), '#f58421', d * 0.342, 2.25, 0.607);
  }
  mesh(group, new T.CircleGeometry(0.104, 28), '#1f5496', 0, 2.25, 0.541).scale.x = 1.3;
  // Join the inlet collar to the case outside the bore.
  for (const d of [-1, 1]) {
    block(group, [0.13, 0.2, 0.7], [d * 0.3, 3.5, 0], green);
    block(group, [0.22, 0.16, 0.69], [d * 0.3, 3.42, 0], yellow);
  }
}

function bowl(group, profile, isolated) {
  // A bowl feeding a high bit or a return uses that bowl's own contact profile.
  // Only the free-drop port wears the shallow exterior from the part photo.
  const [radius, y] = profile.at(-1);
  const points = [
    ...profile,
    [radius + 0.018, y + 0.018],
    [radius + 0.045, y + 0.01],
    [radius + 0.052, y - 0.032],
    [radius + 0.025, y - 0.107],
    ...profile
      .slice(0, -1)
      .reverse()
      .map(([r, h]) => [r + 0.048, h - 0.043]),
    profile[0],
  ];
  const shell = mesh(
    group,
    new T.LatheGeometry(
      points.map((p) => new T.Vector2(...p)),
      64,
    ),
    green,
    0,
    0,
    0,
    {side: T.DoubleSide},
  );
  if (!isolated) return;
  shell.scale.z = 0.86;
  const band = new T.CylinderGeometry(radius + 0.057, radius + 0.043, 0.114, 48, 1, true, -0.88, 1.76);
  mesh(group, band, ribbon ? 'white' : '#28613d', 0, y - 0.056, 0, {map: ribbon}).scale.z = 0.86;
  block(group, [0.41, 0.16, 0.17], [0, y - 0.06, -0.88], green);
}

// A short slotted guide as shown beside the module. Map each point back
// through the actual rail cross-sections, including their changing slope.
function guide(group, vertices, start) {
  const v = (i) => new T.Vector3().fromArray(vertices, i).divideScalar(u);
  const left = [],
    right = [];
  for (let k = start * 12; k < vertices.length; k += 12) {
    left.push(v(k + 3));
    right.push(v(k + 6));
  }
  const length = left.at(-1).z - left[0].z;
  const width = left[0].distanceTo(right[0]);
  const height = v(start * 12).distanceTo(left[0]);
  for (const side of [0, -1, 1]) {
    const w = side ? height : width;
    const shape = new T.Shape();
    shape.moveTo(0, 0);
    shape.lineTo(length, 0);
    shape.lineTo(length, w);
    shape.lineTo(0, w);
    shape.closePath();
    const hole = new T.Path(),
      r = 0.055;
    hole.absarc(0.18 * length, 0.48 * w, r, Math.PI / 2, (3 * Math.PI) / 2);
    hole.absarc(0.82 * length, 0.48 * w, r, -Math.PI / 2, Math.PI / 2);
    hole.closePath();
    shape.holes.push(hole);
    const g = molded(shape, 0.043, 0.012);
    const pos = g.getAttribute('position'),
      a = new T.Vector3(),
      b = new T.Vector3();
    for (let j = 0; j < pos.count; j++) {
      const z = left[0].z + pos.getX(j),
        y = pos.getY(j),
        d = pos.getZ(j);
      let i = 1;
      while (i + 1 < left.length && left[i].z < z) i++;
      const t = (z - left[i - 1].z) / (left[i].z - left[i - 1].z);
      a.lerpVectors(left[i - 1], left[i], t);
      b.lerpVectors(right[i - 1], right[i], t);
      a.lerp(b, side === 0 ? y / width : side === 1 ? 1 + d / width : -d / width);
      pos.setXYZ(j, a.x, a.y + (side ? y : -d), a.z);
    }
    g.computeVertexNormals();
    mesh(group, g, blue, 0, 0, 0, {side: T.DoubleSide});
  }
}

function receiver(group, shape) {
  // The yellow M-08 chutes and blue rail extensions meet at one shared
  // section. Derive both sides of the trough from the contact vertices.
  const p = shape.vertices,
    split = chutePoints(1).length - 1;
  function section(a, b, color) {
    const vertices = [],
      indices = [];
    const profile = [
      [-0.06, 1],
      [-0.032, 1.042],
      [0, 1],
      [0, 0.06],
      [0.044, 0],
      [0.956, 0],
      [1, 0.06],
      [1, 1],
      [1.032, 1.042],
      [1.06, 1],
      [1.06, -0.12],
      [-0.06, -0.12],
    ];
    const n = profile.length;
    for (let i = a; i <= b; i++) {
      const k = 12 * i + 3;
      for (const [t, h] of profile)
        for (let j = k; j < k + 3; j++)
          vertices.push((p[j] + t * (p[j + 3] - p[j]) + h * (p[j - 3] - p[j])) / u);
      if (i === a) continue;
      for (let j = 0; j < n; j++) {
        const index = (i - a - 1) * n,
          l = index + j,
          r = index + ((j + 1) % n);
        indices.push(l, r, l + n, r, r + n, l + n);
      }
    }
    // Cap the wall rims and underside, leaving the two mouths open.
    const cap = T.ShapeUtils.triangulateShape(
      profile.map((p) => new T.Vector2(...p)),
      [],
    );
    for (const face of cap)
      indices.push(
        ...face,
        ...face
          .slice()
          .reverse()
          .map((j) => j + (b - a) * n),
      );
    const g = new T.BufferGeometry();
    g.setAttribute('position', new T.Float32BufferAttribute(vertices, 3));
    g.setIndex(indices);
    g.computeVertexNormals();
    mesh(group, g, color, 0, 0, 0, {side: T.DoubleSide});
  }
  section(0, split, yellow);
  guide(group, p, split);
}

// In metres. Every child inherits its parent's actual transform, including
// the free hinge's entire rotation. Hidden shells have no effect on contacts.
export function bitSkin(part, body, entry) {
  const group = new T.Group();
  group.scale.setScalar(u);
  if (part.kind === 'M-08 funnel') {
    const v = body.shape.vertices;
    bowl(
      group,
      [0, 3, 6].map((i) => [v[i] / u, v[i + 1] / u]),
      false,
    );
  } else if (part.kind === 'M-08 Bit') {
    if (body.id.endsWith('/rocker')) {
      for (const c of body.shape.children)
        block(
          group,
          c.shape.size.map((x) => x / u),
          c.position.map((x) => x / u),
          green,
          0.014,
        );
    } else if (body.id.includes('/cheek')) {
      const front = body.id.endsWith('/cheek1');
      const shell = new T.Group();
      shell.position.set(0, -3.13, front ? -0.34 : 0.34);
      casework(shell, front);
      if (front && part.ports.in.every((v, i) => v === entry[i]))
        bowl(
          shell,
          [
            [0.22, 3.55],
            [0.22, 3.6],
            [0.49, 3.62],
            [0.73, 3.68],
            [0.95, 3.79],
            [1.036, 3.9],
            [1.04, 4.0],
          ],
          true,
        );
      group.add(shell);
    } else if (body.id.includes('/rail')) receiver(group, body.shape);
    else throw Error('Unrecognized M-08 body ' + body.id);
  } else return null;
  return group;
}
