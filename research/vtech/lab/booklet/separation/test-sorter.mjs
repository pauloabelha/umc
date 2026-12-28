import assert from 'node:assert/strict';
import {initPhysics} from '../../m56/physics.mjs';
import {createWorld, buildBarrel} from '../shared-physics/components.mjs';
import {installSorter, metres} from '../shared-physics/sorter.mjs';

import {interference} from './clearance.mjs';
await initPhysics();
const world = createWorld();
const close = (u, v, eps = 1e-7) => assert(Math.hypot(...u.map((x, i) => x - v[i])) < eps);
function force(sorter, point) {
  const [x, y, z] = point,
    f = {x: 0, y: 0, z: 0};
  sorter.apply(f, {translation: () => ({x, y, z})}, 0.004);
  return Object.values(f);
}
try {
  const [X] = buildBarrel(world, {rim: 0.4}).sorters;
  const raised = X.geometry.filter((s) => s.id === 'X/near' && s.size[1] === 0.4);
  assert.equal(raised.length, 2);
  const near = X.display['X/near'];
  assert.equal(near.filter((s) => !s.physical).length, 2);
  for (const wall of raised) {
    assert(near.some((s) => s.physical && s.p === wall.position && s.size === wall.size));
    const matches = [...X.colliders].filter(([h, id]) => {
      if (id !== wall.id) return false;
      const col = world.getCollider(h);
      return (
        Math.hypot(...Object.values(col.translation()).map((x, i) => x - metres(wall.position)[i])) <
        1e-7
      );
    });
    assert.equal(matches.length, 1);
    const collider = world.getCollider(matches[0][0]);
    close(
      Object.values(collider.halfExtents()),
      metres(wall.size).map((x) => x / 2),
    );
  }
  const [old] = buildBarrel(world).sorters;
  assert(!old.geometry.some((s) => s.id === 'X/near' && s.size[1] === 0.4));
  const original = interference(old),
    candidate = interference(X);
  assert.equal(original.length, 1);
  assert.equal(candidate.length, 2);
  close(
    candidate.map((r) => r.mm),
    [-0.47014, -0.55317],
    1e-5,
  );
  console.log('Static receiver intersections in mm', {original, candidate});
  const [broken] = buildBarrel(world, {rim: 0.4}, 'X/near').sorters;
  assert(!broken.display['X/near'] && !broken.geometry.some((s) => s.id === 'X/near'));
  assert(![...broken.colliders.values()].includes('X/near'));
  for (const s of [X, installSorter(world, 'S', {alongZ: true, throat: [2, -7, 3]})]) {
    const p = metres(s.toWorld(s.strip.p(0.55, -0.3)));
    const initial = force(s, p);
    assert(Math.hypot(...initial) > 0.01);
    const offset = [1.45, -0.48, 0.21];
    s.translateField(offset);
    close(force(s, p), [0, 0, 0]);
    close(
      force(
        s,
        p.map((v, i) => v + offset[i]),
      ),
      initial,
      1e-12,
    );
  }
} finally {
  world.free();
}
console.log(
  'OK: corrected collider dimensions, display, omission, default fixture, two field placements',
);
