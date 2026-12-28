// XL100E inventory (ultimate-xl100e-build.pdf, p. 2) and the wheel
// in references/vtech/images/wheel-closeup.jpg. The skin is local to the
// existing body in metres. The view alone handles its pose and rotation.
import * as T from 'three';
import {RoundedBoxGeometry} from 'three/addons/geometries/RoundedBoxGeometry.js';
import {mergeGeometries} from 'three/addons/utils/BufferGeometryUtils.js';
import {motorBase, pocketWheel} from '../../../../../src/simulator/wheel-model.js';
import {plastic, withUV} from './plastic.mjs';

function shell(geometry, color) {
  return new T.Mesh(withUV(geometry, 0.06), plastic(color, {side: T.DoubleSide}));
}

// Keep the original profile, eight apertures and printed markings. Batch
// same-coloured markings instead of issuing 43 draws per moving rotor.
// Cache only geometry templates, with independent resources per assembly.
let wheel;
function rotor(spec) {
  const key = JSON.stringify(spec);
  if (key !== wheel?.key) {
    const source = pocketWheel(spec);
    const groups = new Map();
    for (const piece of source.children) {
      let g = piece.geometry;
      if (g.type === 'ExtrudeGeometry') {
        const {shapes, options} = g.parameters;
        const outline = new T.Shape(shapes.getPoints(32));
        outline.holes = shapes.holes;
        g = new T.ExtrudeGeometry(outline, {...options, bevelSegments: 1, curveSegments: 10});
        g.translate(0, 0, -spec.depth / 2);
        const uv = g.attributes.uv;
        for (let i = 0; i < uv.count; i++) uv.setXY(i, uv.getX(i) / 0.06, uv.getY(i) / 0.06);
      } else if (g.type === 'TorusGeometry') {
        const {radius, tube} = g.parameters;
        // Place the raised bead on the bevel rather than inside it.
        g = new T.TorusGeometry(radius, tube, 6, 64).translate(0, 0, 0.035 * spec.depth);
      }
      piece.updateMatrix();
      const ink = piece.material.color.getHex();
      const color = ink === 0xfff4cf ? 0xffd177 : ink === 0xd9fcff ? 0x8ae6f4 : ink;
      if (!groups.has(color)) groups.set(color, []);
      groups.get(color).push((g.index ? g.toNonIndexed() : g).applyMatrix4(piece.matrix));
    }
    wheel = {key, layers: [...groups].map(([color, parts]) => [color, mergeGeometries(parts)])};
  }
  const assembly = new T.Group();
  for (const [color, geometry] of wheel.layers) assembly.add(shell(geometry.clone(), color));
  return assembly;
}

function lift(body, geometry) {
  if (body.visual?.kind === 'pocket-wheel') return rotor(body.visual);
  const size = body.shape.size;
  // Keep mating deck ends square. A bevel here lowers the port lip.
  const tray = shell(
    body.shape.kind === 'trimesh'
      ? geometry.clone()
      : body.id.endsWith('-floor')
        ? new T.BoxGeometry(...size)
        : new RoundedBoxGeometry(...size, 1, 0.0015),
    body.color,
  );
  if (body.id.endsWith('/in-floor')) {
    // The full-size legacy display base intrudes into the bottom pocket.
    // Keep the yellow case profile, fitting it below the intake instead.
    // Trimmed intakes bake the deck rotation into the mesh. Their
    // casing remains in the original wheel's local frame.
    let casing;
    if (body.casing) {
      casing = motorBase(body.casing.size);
      casing.position.fromArray(body.casing.position);
      casing.quaternion.fromArray(body.casing.rotation);
    } else {
      const [w, h, d] = size,
        height = 0.35 * d;
      casing = motorBase([1.25 * w, height, d]);
      casing.position.set(0, -(h + height) / 2, -0.18 * d);
    }
    for (const piece of casing.children) {
      if (piece.geometry.type === 'RoundedBoxGeometry') {
        const {width, height, depth, radius} = piece.geometry.parameters;
        piece.geometry = new RoundedBoxGeometry(width, height, depth, 1, radius);
      }
      piece.material = plastic(piece.material.color);
    }
    tray.add(casing);
  }
  return tray;
}

// T-06 and T-07 have one and two narrow openings along the deck.
// Apertures are cosmetic. The running surface stays continuous in Rapier.
function straight(body) {
  const [length, thickness, width] = body.shape.size;
  if (!body.id.endsWith('/floor'))
    return shell(new RoundedBoxGeometry(...body.shape.size, 1, 0.0015), body.color);
  const section = new T.Shape();
  section.moveTo(-length / 2, -width / 2);
  section.lineTo(length / 2, -width / 2);
  section.lineTo(length / 2, width / 2);
  section.lineTo(-length / 2, width / 2);
  section.closePath();
  const count = length < 0.04 ? 0 : length > 3.5 * width ? 2 : 1;
  const run = length / (count || 1),
    r = 0.055 * width;
  for (let i = 0; i < count; i++) {
    const slot = new T.Path(),
      start = i * run - length / 2;
    slot.absarc(start + 0.17 * run, 0, r, Math.PI / 2, (3 * Math.PI) / 2);
    slot.absarc(start + 0.83 * run, 0, r, -Math.PI / 2, Math.PI / 2);
    slot.closePath();
    section.holes.push(slot);
  }
  const g = new T.ExtrudeGeometry(section, {depth: thickness, curveSegments: 5, bevelEnabled: false});
  g.rotateX(-Math.PI / 2).translate(0, -thickness / 2, 0);
  return shell(g.deleteAttribute('uv'), body.color);
}

// Follow the eight corners of every collider cross-section in channel.js,
// including the exact ramp slope and both end tangents. The red T-04's
// three windows are repeated on both sides. The yellow ramp is an
// unmeasured channel, longer than the M-06 wedge in the inventory.
function channel(body, slots) {
  const {vertices: v} = body.shape;
  const rows = v.length / 24;
  const positions = [],
    indices = [];
  const point = (i, k) => new T.Vector3().fromArray(v, i * 24 + k * 3);
  // Include the original sections and sample the rounded ends of the
  // openings more finely without making the long straight walls denser.
  const stations = new Set(Array.from({length: rows}, (_, i) => i / (rows - 1)));
  if (slots)
    for (const third of [0, 1, 2])
      for (const sign of [-1, 1]) {
        for (let a = 0; a <= 5; a++)
          stations.add((third + 0.5 + sign * (0.27 + 0.12 * Math.sin((a * Math.PI) / 10))) / 3);
      }
  const sections = [...stations].sort((a, b) => a - b);
  // A closed profile at each station sweeps into a strip. All locations
  // are linear combinations of the source corners in this body frame.
  function sweep(profile) {
    let previous;
    for (const t of sections) {
      const station = t * (rows - 1);
      const j = Math.min(Math.floor(station), rows - 2);
      const corner = (k) => point(j, k).lerp(point(j + 1, k), station - j);
      const section = profile(corner, t);
      const at = positions.length / 3;
      for (const p of section) positions.push(p.x, p.y, p.z);
      if (t === 0 || t === 1)
        for (let k = 2; k < section.length; k++) indices.push(at, at + k - 1, at + k);
      if (t > 0)
        for (let k = 0; k < section.length; k++) {
          const l = (k + 1) % section.length;
          indices.push(previous + k, at + k, previous + l, at + k, at + l, previous + l);
        }
      previous = at;
    }
  }
  sweep((c) => {
    const a = c(0),
      b = c(1),
      y = c(4).y;
    return [a, b, new T.Vector3(b.x, y, b.z), new T.Vector3(a.x, y, a.z)];
  });
  for (const [outer, inner, bottom] of [
    [2, 3, 4],
    [7, 6, 5],
  ]) {
    const wall = (c, t, upper) => {
      const h = c(inner).y - c(bottom).y;
      const span = Math.max(0, Math.abs(((t * 3) % 1) - 0.5) - 0.27);
      const gap = slots ? 0.14 * Math.sqrt(Math.max(0, 1 - (span / 0.12) ** 2)) : 0;
      const y0 = upper ? 0.55 + gap : 0,
        y1 = upper ? 1 : 0.55 - gap;
      const at = (lateral, y) => {
        const p = c(inner).lerp(c(outer), lateral);
        p.y += (y - 1) * h;
        return p;
      };
      return upper
        ? [at(0, y0), at(1, y0), at(1, y1 - 0.04), at(0.74, y1), at(0.26, y1), at(0, y1 - 0.04)]
        : [at(0, y0), at(1, y0), at(1, y1), at(0, y1)];
    };
    sweep((c, t) => wall(c, t, false));
    sweep((c, t) => wall(c, t, true));
  }
  const geo = new T.BufferGeometry();
  geo.setAttribute('position', new T.Float32BufferAttribute(positions, 3));
  geo.setIndex(indices);
  const flat = geo.toNonIndexed();
  flat.computeVertexNormals();
  return shell(flat, body.color);
}

export function returnSkin(part, body, geometry) {
  switch (part.kind) {
    case 'FerryElevator':
      return lift(body, geometry);
    case 'Curve90':
    case 'Ramp':
      return channel(body, part.kind === 'Curve90');
    case 'Support cube':
      return shell(new RoundedBoxGeometry(...body.shape.size, 2, 0.002), body.color);
    case 'Passive Y':
    case 'Y collector':
    case 'Mounting seat':
    case 'M-08 funnel':
    case 'Beveled seam':
      return shell(geometry.clone(), body.color);
    case 'StraightTrack':
      return body.shape.kind === 'trimesh' ? channel(body, false) : straight(body);
    default:
      return null;
  }
}
