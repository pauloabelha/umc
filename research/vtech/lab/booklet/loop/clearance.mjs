// Static geometry screen. A segment strictly piercing another leaf's triangle
// is an interference witness, even if those fixed surfaces both guide a ball.
// This cannot certify fit, swept clearance, housings or connector tolerances.
import {Vector3, Quaternion, Box3, Ray, Triangle} from 'three';
import {makeLoop} from './assembly.mjs';
import {boxes} from './dynamics.mjs';

export function triangles(body) {
  const {position, shape, rotation} = body;
  const s =
    shape.kind === 'trimesh'
      ? shape
      : boxes(
          shape.kind === 'compound' ? shape.children : [{shape, position: [0, 0, 0], rotation: [0, 0, 0, 1]}]
        );
  const q = new Quaternion(...rotation),
    p = new Vector3(...position);
  const v = [];
  for (let i = 0; i < s.vertices.length; i += 3)
    v.push(new Vector3().fromArray(s.vertices, i).applyQuaternion(q).add(p));
  const faces = [];
  for (let i = 0; i < s.indices.length; i += 3) {
    const f = s.indices.slice(i, i + 3).map((j) => v[j]);
    faces.push({f, bounds: new Box3().setFromPoints(f)});
  }
  return {...body, bounds: new Box3().setFromPoints(v), faces};
}
function pierce(a, b) {
  for (let i = 0; i < 3; i++) {
    const start = a[i],
      end = a[(i + 1) % 3];
    const ray = new Ray(start, end.clone().sub(start).normalize());
    const hit = ray.intersectTriangle(...b, false, new Vector3());
    if (
      hit &&
      Math.min(...Triangle.getBarycoord(hit, ...b, new Vector3()).toArray()) > 1e-6 &&
      start.distanceTo(hit) > 1e-6 &&
      end.distanceTo(hit) > 1e-6 &&
      start.distanceTo(hit) < start.distanceTo(end)
    )
      return hit.toArray();
  }
}
function witness(a, b) {
  if (!a.bounds.intersectsBox(b.bounds)) return;
  for (const x of a.faces)
    for (const y of b.faces) {
      if (!x.bounds.intersectsBox(y.bounds)) continue;
      const hit = pierce(x.f, y.f) ?? pierce(y.f, x.f);
      if (hit) return hit;
    }
}
export function clearance(exp) {
  const parts = exp.bodies.map(triangles);
  const hits = [];
  for (let i = 0; i < parts.length; i++)
    for (const b of parts.slice(i + 1)) {
      const a = parts[i];
      if (a.owner === b.owner) continue;
      const point = witness(a, b);
      if (point) {
        const adjacent = exp.connections.some(
          ({from, to}) =>
            (from.component === a.owner && to.component === b.owner) ||
            (from.component === b.owner && to.component === a.owner)
        );
        hits.push({a: a.id, b: b.id, point, adjacent});
      }
    }
  return hits;
}
if (process.argv[1]?.endsWith('/loop/clearance.mjs'))
  for (const counter of [false, true])
    console.log(JSON.stringify({counter, hits: clearance(makeLoop({counter}))}));
