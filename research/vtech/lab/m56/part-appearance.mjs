// Display-only reconstruction from the same modeled parts and coordinates.
// The visual shell never adds a Rapier collider or certifies a stock fit.
import * as THREE from 'three';
import {RoundedBoxGeometry} from 'three/addons/geometries/RoundedBoxGeometry.js';
import {colors} from './catalog.mjs';
const v=p=>new THREE.Vector3(...p), Y=new THREE.Vector3(0,1,0);
function orientation(s){
 const q=new THREE.Quaternion();
 if(s.rotation)q.setFromAxisAngle(Y,s.rotation[0]).multiply(new THREE.Quaternion().setFromAxisAngle(new THREE.Vector3(0,0,1),s.rotation[1]));
 else q.setFromAxisAngle(new THREE.Vector3(0,0,1),s.rot||0);
 return q;
}
const mat=(color,options={})=>new THREE.MeshStandardMaterial({color,roughness:.26,metalness:.03,...options});
function box(size,m,r=.035){
 const [x,y,z]=size;
 const g=new RoundedBoxGeometry(x,y,z,1,Math.min(r,x/3,y/3,z/3));
 return new THREE.Mesh(g,m);
}
function block(g,size,pos,m,r){const o=box(size,m,r);o.position.set(...pos);g.add(o);return o;}
const recolor=(color,soft)=>soft?new THREE.Color(color).lerp(new THREE.Color('#f4f3ef'),.20):color;
// Derived from the archived B01 source silhouette used in the existing UMC lab.
// An arched hollow body, seam, connector tabs and molded corner pillars.
function support(s){
 const g=new THREE.Group(),m=mat(recolor(colors[s.color],false));
 const arch=new THREE.Shape();
 arch.moveTo(-.45,-.43);arch.lineTo(-.29,-.43);
 arch.absarc(0,-.43,.29,Math.PI,0,true);
 arch.lineTo(.45,-.43);arch.lineTo(.45,.35);arch.lineTo(.36,.35);
 arch.lineTo(.36,.45);arch.lineTo(-.36,.45);arch.lineTo(-.36,.35);arch.lineTo(-.45,.35);arch.closePath();
 const geo=new THREE.ExtrudeGeometry(arch,{depth:.09,bevelEnabled:false,steps:1,curveSegments:7});
 geo.translate(0,0,-.045);
 for(let k=0;k<4;k++){const a=k*Math.PI/2,o=new THREE.Mesh(geo,m);o.rotation.y=a;o.position.set(Math.sin(a)*.39,0,Math.cos(a)*.39);g.add(o)}
 for(const x of [-.35,.35])for(const z of [-.35,.35]){
  block(g,[.14,.84,.14],[x,0,z],m,.025);block(g,[.15,.10,.15],[x,.47,z],m,.018);
 }
 // Top U socket remains visibly open, not a solid block.
 for(const z of [-.33,.33])block(g,[.75,.10,.13],[0,.43,z],m);
 for(const z of [-.46,.46])block(g,[.34,.18,.12],[0,-.1,z],m);
 g.scale.y=s.height||1;return g;
}
function baseTile(s){
 const g=new THREE.Group(),m=mat('#a5a8aa');
 // P01 lattice: an open square, cross-shaped edge clips, not a solid floor.
 for(const d of [-1,1]){
  block(g,[.95,.12,.18],[0,0,d*.38],m,.025);
  block(g,[.18,.12,.95],[d*.38,0,0],m,.025);
 }
 for(const x of [-.47,.47])for(const z of [-.16,.16])block(g,[.12,.095,.12],[x,0,z],m,.018);
 return g;
}

// VTech 571603 p. 7 and the 5716 product close-up show the two open
// buckles hanging *below* a clear amber rail. All molding thicknesses,
// the aperture and the printed markings are visual estimates in cells.
// Only the original strip underside supplies a contact.
function amber(opacity, color = '#fa8507') {
  return mat(color, {roughness: 0.17, transparent: true, depthWrite: false, opacity});
}

function clip(s) {
  const g = new THREE.Group(),
    [x] = s.size,
    resin = amber(0.54),
    edge = amber(0.85, '#d96600');
  // Local YZ section. Preserve the modeled end stations and leave a
  // through-hole for the marble on both sides of the magnetic strip.
  const outline = new THREE.Shape();
  outline.moveTo(-0.49, 0.14);
  outline.lineTo(-0.49, -0.39);
  outline.absarc(0, -0.39, 0.49, Math.PI, 2 * Math.PI);
  outline.lineTo(0.49, 0.14);
  outline.closePath();
  const opening = new THREE.Path();
  opening.absarc(0, -0.355, 0.435, 0, 2 * Math.PI, true);
  outline.holes.push(opening);
  const thickness = x * 0.54;
  const geometry = new THREE.ExtrudeGeometry(outline, {
    depth: thickness,
    bevelThickness: 0.013,
    bevelSize: 0.012,
    bevelSegments: 3,
    curveSegments: 20,
  });
  geometry.translate(0, 0, -thickness / 2);
  geometry.rotateY(Math.PI / 2);
  const buckle = new THREE.Mesh(geometry, resin);
  buckle.name = 'Open buckle';
  g.add(buckle);
  // Molded rim catches the light without filling the bore.
  const rim = new THREE.TorusGeometry(0.462, 0.012, 8, 48);
  for (const side of [-1, 1]) {
    const bead = new THREE.Mesh(rim, edge);
    bead.rotation.y = Math.PI / 2;
    bead.position.set(side * (thickness / 2 + 0.012), -0.355, 0);
    g.add(bead);
  }
  block(g, [x, 0.114, 1.01], [0, 0.132, 0], resin);
  // The shoulder joins the upright buckle to the inclined bar, including
  // the uphill end where a square cut would leave a slit of daylight.
  const inward = s.id.includes('near') ? 1 : -1;
  block(g, [0.16, 0.126, 0.48], [(inward * x) / 2, 0.132, 0], resin);
  for (const sign of [-1, 1]) {
    block(g, [x, 0.167, 0.13], [0, 0.142, sign * 0.452], edge);
    block(g, [x * 0.62, 0.074, 0.12], [0, 0.247, sign * 0.452], resin, 0.015);
    block(g, [x * 0.65, 0.147, 0.075], [0, -0.025, sign * 0.465], resin);
  }
  return g;
}

// Draw the direction chevrons and horseshoe in one tile. Using a data
// texture makes the same material available to the lab and headless tests.
let tapeMap;
function directionTape() {
  if (tapeMap) return tapeMap;
  const width = 192,
    height = 96,
    pixels = new Uint8Array(4 * width * height);
  for (let j = 0; j < height; j++)
    for (let i = 0; i < width; i++) {
      const y = j / height - 0.5,
        x = i / height;
      const chevron = x + Math.abs(y) * 0.77;
      const u = (x - 1.55 + y) * Math.SQRT1_2,
        v = (y - x + 1.55) * Math.SQRT1_2;
      const r = Math.hypot(u, Math.min(v, 0));
      const magnet = r < 0.295 && r > 0.132 && v < 0.26;
      const ink = magnet
        ? [255, 249, 229]
        : chevron > 0.58 && chevron < 1.05 && Math.abs(y) < 0.45
          ? [255, 205, 5]
          : chevron > 0.31 && chevron < 0.55 && Math.abs(y) < 0.45
            ? [224, 133, 7]
            : [31, 25, 39];
      pixels.set([...ink, 255], 4 * (i + width * j));
    }
  const map = new THREE.DataTexture(pixels, width, height);
  map.colorSpace = THREE.SRGBColorSpace;
  map.wrapS = THREE.RepeatWrapping;
  map.repeat.x = 4;
  map.generateMipmaps = true;
  map.magFilter = THREE.LinearFilter;
  map.minFilter = THREE.LinearMipmapLinearFilter;
  map.needsUpdate = true;
  tapeMap = map;
  return tapeMap;
}

function magneticStrip(s) {
  const g = new THREE.Group(),
    [length, height, width] = s.size;
  block(g, s.size, [0, 0, 0], amber(0.83, '#903c02'), 0.008);
  const rim = amber(0.82);
  for (const side of [-1, 1]) {
    block(g, [length, 0.045, 0.044], [0, -height * 0.25, (side * width) / 2], rim, 0.012);
    block(g, [0.087, height + 0.045, 0.062], [0, 0.014, (side * width) / 2], rim, 0.014);
  }
  return g;
}

function rib(s, tape) {
  const g = new THREE.Group(),
    [length, height, width] = s.size;
  block(g, [length, height + 0.104, width], [0, 0.052, 0], amber(0.72), 0.018);
  const label = new THREE.Mesh(new THREE.PlaneGeometry(length - 0.06, height + 0.055), tape);
  const sign = Math.sign(s.p[2]) || 1;
  // Chevrons on the reverse still point toward the downhill end.
  if (sign < 0) {
    label.rotation.y = Math.PI;
    const {uv} = label.geometry.attributes;
    for (let i = 0; i < uv.count; i++) uv.setX(i, 1 - uv.getX(i));
  }
  label.position.set(0, 0.052, sign * (width / 2 + 0.001));
  label.name = 'Direction tape';
  g.add(label);
  return g;
}
function ordinaryBox(s) {
  const m = mat(colors[s.color] || '#a9adb0');
  return box(s.size, m);
}
function position(o, s) {
  o.position.set(...s.p);
  o.quaternion.copy(orientation(s));
  return o;
}
function isChannel(s) {
  return /\/(floor|wall)\d/.test(s.id);
}
// A sweep runs through the original contact stations. Only T-17 rounds
// the corners between them. Its deck openings follow the inventory view.
// The ablation and collider views always retain the original solid beds.
function channelShell(floors, walls) {
  const stations = [];
  for (const s of floors) {
    const end = new THREE.Vector3((s.size[0] - 0.025) / 2, 0, 0).applyQuaternion(orientation(s));
    const mid = v(s.p);
    mid.y += s.size[1] / 2;
    if (!stations.length) stations.push(mid.clone().sub(end));
    stations.push(mid.clone().add(end));
  }
  const id = floors[0].id.split('/floor')[0];
  const catchTray = id.startsWith('T-17');
  const curve = new THREE.CatmullRomCurve3(stations);
  const w = floors[0].size[2] / 2,
    h = walls[0]?.size[1] ?? 0.23,
    t = floors[0].size[1];
  const lip = (walls[0]?.size[2] ?? 0.075) / 2;
  const steps = (stations.length - 1) * (catchTray ? 12 : 1),
    length = curve.getLength();
  const vertices = [],
    indices = [];
  const material = mat(colors[floors[0].color] || '#92969a', {side: THREE.DoubleSide});
  const geo = new THREE.BufferGeometry();
  const shell = new THREE.Mesh(geo, material);
  shell.name = id;
  const rims = [[], []];

  function quad(a, b, c, d) {
    const i = vertices.length / 3;
    for (const q of [a, b, c, d]) vertices.push(q.x, q.y, q.z);
    indices.push(i, i + 1, i + 2, i, i + 2, i + 3);
  }
  // Two pairs of long, round-ended slots. Their dimensions are inferred.
  function slotRadius(u) {
    if (!catchTray) return 0;
    const d = Math.max(0, Math.min(Math.abs(u - 0.273), Math.abs(u - 0.652)) - 0.116) * length;
    return Math.sqrt(Math.max(0, 0.064 ** 2 - d ** 2));
  }
  const half = catchTray ? w * 0.49 : 0;
  let last;
  for (let i = 0; i <= steps; i++) {
    const u = i / steps,
      origin = curve.getPoint(u),
      tangent = curve.getTangent(u);
    const normal = new THREE.Vector3(-tangent.z, 0, tangent.x).normalize();
    const at = (z, y) => origin.clone().addScaledVector(normal, z).addScaledVector(Y, y);
    const r = slotRadius(u);
    const spans = catchTray
      ? [
          [-w + lip, -half - r],
          [-half + r, half - r],
          [half + r, w - lip],
        ]
      : [[-w + lip, w - lip]];
    const deck = spans.map(([left, right]) => [at(left, 0), at(right, 0), at(right, -t), at(left, -t)]);
    const sides = [-1, 1].map((sign, j) => {
      const inside = sign * (w - lip),
        outside = sign * (w + lip);
      rims[j].push(at(sign * w, h));
      return [at(inside, 0), at(inside, h), at(outside, h), at(outside, -t), at(inside, -t)];
    });
    // Close both ends around the aperture, leaving the marble path open.
    if (!i || i === steps) {
      for (const span of deck) quad(...span);
      for (const [, b, c, d, e] of sides) quad(e, b, c, d);
    }
    if (last) {
      for (const [j, [a, b, c, d]] of deck.entries()) {
        const [A, B, C, D] = last.deck[j];
        quad(A, a, b, B);
        quad(D, C, c, d);
        if (r || last.r) {
          if (j > 0) quad(A, D, d, a);
          if (j < deck.length - 1) quad(B, b, c, C);
        }
      }
      for (const [j, side] of sides.entries()) {
        const prev = last.sides[j];
        for (let k = 0; k < 4; k++) quad(prev[k], side[k], side[k + 1], prev[k + 1]);
      }
    }
    last = {deck, sides, r};
  }
  geo.setAttribute('position', new THREE.Float32BufferAttribute(vertices, 3));
  geo.setIndex(indices);
  geo.computeVertexNormals();
  for (const points of rims) {
    const path = new THREE.CatmullRomCurve3(points);
    shell.add(
      new THREE.Mesh(new THREE.TubeGeometry(path, Math.max(steps, 10), lip * 1.22, 10), material),
    );
  }
  // Only the first span represents the blue B-01 socket. The long
  // descending extension is a provisional collector, with no tower.
  if (id.startsWith('B-01')) {
    const collar = new THREE.Group(),
      bed = floors[0],
      span = bed.size[0] - 0.025;
    for (const sign of [-1, 1]) {
      const z = sign * (w + lip);
      block(collar, [span, h + t, 0.128], [0, h / 2, z], material);
      block(collar, [span * 0.91, 0.069, 0.148], [0, h + t / 2 + 0.038, z], material, 0.018);
    }
    shell.add(position(collar, bed));
  }
  return shell;
}
export function buildPartViews(shapes) {
  const parts = new THREE.Group(),
    collision = new THREE.Group(),
    channels = new Map();
  let tape;
  for (const s of shapes) {
    if (s.id === 'test-bench floor') continue;
    if (s.physical) {
      const c = new THREE.Mesh(new THREE.BoxGeometry(...s.size), mat(colors[s.color] || '#a9adb0'));
      collision.add(position(c, s));
    }
    if (isChannel(s)) {
      const k = s.id.split(/\/(?:floor|wall)\d/)[0];
      if (!channels.has(k)) channels.set(k, {floors: [], walls: []});
      channels.get(k)[/\/floor\d/.test(s.id) ? 'floors' : 'walls'].push(s);
      continue;
    }
    let o;
    if (s.kind === 'support') o = support(s);
    else if (s.kind === 'base') o = baseTile(s);
    else if (s.id.includes('mounting clip')) o = clip(s);
    else if (s.id === 'M-56/contact strip') o = magneticStrip(s);
    else if (s.id === 'M-56/mold rib') o = rib(s, (tape ??= mat('#fff', {map: directionTape()})));
    else o = ordinaryBox(s);
    o.name = s.id;
    parts.add(position(o, s));
  }
  for (const {floors, walls} of channels.values())
    if (floors.length) parts.add(channelShell(floors, walls));
  parts.name = 'stock-inspired display';
  collision.name = 'original physical colliders';
  collision.visible = false;
  return {parts, collision};
}
