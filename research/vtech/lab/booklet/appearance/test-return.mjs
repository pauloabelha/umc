import assert from 'node:assert/strict';
import * as T from 'three';
import {createLoop} from '../loop/index.mjs';
import {buildDisplay} from '../part-view.mjs';

let apertures = 0,
  mouths = 0;
const vec = (p) => new T.Vector3(...p);

for (const counter of [false, true]) {
  const run = await createLoop({counter});
  try {
    const {exp} = run;
    const {world, bodies, byId} = buildDisplay(exp, true);
    const wheels = exp.bodies.filter((b) => b.drive);
    assert.equal(wheels.length, counter ? 13 : 6);
    world.updateMatrixWorld();
    const bounds = exp.bodies.map((b) =>
      new T.Box3().setFromObject(bodies.get(b.id).getObjectByName('parts'), true),
    );
    for (const body of exp.bodies) {
      const part = byId.get(body.owner);
      const deck = body.id.endsWith('-floor');
      if (!deck && !['Ramp', 'Curve90', 'StraightTrack'].includes(part.kind)) continue;
      if (body.id.endsWith('wall')) continue;
      const skin = bodies.get(body.id).getObjectByName('parts');
      if (body.id.endsWith('/in-floor')) {
        // The yellow motor shell added to the inlet must not touch any
        // other part. This says nothing about existing tray overlaps.
        const box = new T.Box3().setFromObject(skin.children[0], true);
        for (const [i, other] of exp.bodies.entries())
          if (other.owner !== body.owner)
            assert(!bounds[i].intersectsBox(box), body.id + ' housing meets ' + other.id);
      }
      const g = skin.geometry.index ? skin.geometry.toNonIndexed() : skin.geometry;
      // The floor at each port must meet the named plane at exactly the
      // same height, even on the descending return.
      const ports = deck
        ? [body.id.endsWith('/in-floor') ? part.ports.in : part.ports.out]
        : Object.values(part.ports);
      for (const port of ports) {
        const mouth = vec(port);
        const pos = g.attributes.position,
          tri = new T.Triangle(),
          nearest = new T.Vector3();
        let gap = Infinity;
        for (let i = 0; i < pos.count; i += 3) {
          tri.setFromAttributeAndIndices(pos, i, i + 1, i + 2);
          for (const p of [tri.a, tri.b, tri.c]) p.applyMatrix4(skin.matrixWorld);
          tri.closestPointToPoint(mouth, nearest);
          gap = Math.min(gap, mouth.distanceTo(nearest));
        }
        assert(gap < 1e-7, body.id + ' gap ' + gap);
        mouths++;
      }
    }
    for (const state of [run.snapshot(), run.step(233)]) {
      for (const b of wheels) {
        const pose = state.current.mechanisms.find((o) => o.id === b.id);
        const group = bodies.get(b.id),
          skin = group.getObjectByName('parts');
        const q = new T.Quaternion(...pose.rotation).normalize();
        group.quaternion.copy(q);
        group.position.fromArray(pose.position);
        group.updateMatrixWorld();
        const hits = (point) => {
          const axis = new T.Vector3(0, 0, -1).applyQuaternion(q);
          const origin = point.applyQuaternion(q).add(group.position).addScaledVector(axis, -0.1);
          return new T.Raycaster(origin, axis).intersectObject(skin).length;
        };
        // Probe the independently defined physical rings and the solid
        // spokes between them. A rotated decal or closed disk fails.
        const boxes = b.shape.children;
        for (let i = 0; i < 8; i++) {
          const center = boxes
            .slice(16 * i, 16 * i + 16)
            .reduce((p, c) => p.add(vec(c.position)), new T.Vector3());
          assert.equal(hits(center.divideScalar(16)), 0, b.id + ' pocket ' + i);
          assert(hits(vec(boxes[128 + i].position)) > 0, b.id + ' spoke ' + i);
          apertures++;
        }
      }
    }
  } finally {
    run.dispose();
  }
}
assert.equal(apertures, 304);
assert.equal(mouths, 92);
console.log({apertures, mouths});
