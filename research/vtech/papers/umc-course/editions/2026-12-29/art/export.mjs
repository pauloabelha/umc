// Draw the same parts and transforms as the VTech view, with A at 0.
// Node omits the browser-only printed textures. Positions are in metres.
import {writeFileSync} from 'node:fs';
import {makeCompact} from '../../../../../lab/booklet/compact/assembly.mjs';
import {buildDisplay} from '../../../../../lab/booklet/part-view.mjs';
import {modelGeometry} from '../../../../../lab/booklet/m08/dynamics.mjs';
import {u} from '../../../../../lab/booklet/m08/assembly.mjs';

const loop = makeCompact({bit: 0});
const {bodies, world} = buildDisplay(loop, true);
world.updateMatrixWorld(true);
const pieces = [];
for (const [id, part] of bodies) {
  part.traverseVisible((obj) => {
    if (!obj.isMesh) return;
    const geo = obj.geometry.clone().applyMatrix4(obj.matrixWorld);
    const points = geo.attributes.position;
    const index = geo.index?.array ?? Array.from({length: points.count}, (_, i) => i);
    const faces = [], verts = [], ids = new Map();
    // Weld duplicate triangle corners, retaining distinct noncoincident surfaces.
    const vertex = (i) => {
      const v = [points.getX(i), -points.getZ(i), points.getY(i)];
      const key = v.map((x) => Math.round(x * 1e7)).join(',');
      if (!ids.has(key)) {
        ids.set(key, verts.length);
        verts.push(v);
      }
      return ids.get(key);
    };
    for (let i = 0; i < index.length; i += 3) {
      const face = [vertex(index[i]), vertex(index[i + 1]), vertex(index[i + 2])];
      if (new Set(face).size === 3) faces.push(face);
    }
    pieces.push({id, color: obj.material.color.toArray(), verts, faces});
  });
}
const [x, y, z] = loop.entry;
writeFileSync(process.argv[2], JSON.stringify({
  pieces, floor: loop.floor, marble: [x, -z, y], radius: modelGeometry.radius * u,
}));
