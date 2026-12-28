import assert from 'node:assert/strict';
import * as THREE from 'three';
import {readFileSync} from 'node:fs';
import {initPhysics, createLab} from './physics.mjs';
import {PITCH, RADIUS} from './catalog.mjs';
import {buildPartViews} from './part-appearance.mjs';
import {createBranchPhysics, createSharedPhysics} from '../booklet/shared-physics/index.mjs';
import {partSkin} from '../booklet/mechanisms/skins.mjs';

const {center, localOffsets, localSpeeds} = JSON.parse(
  readFileSync(new URL('./basin-protocol.json', import.meta.url)),
);
await initPhysics();
const fixture = () => createLab('m56', {sourceHandoff: 'b01', ...center});
const lab = fixture();
const physical = lab.shapes.filter((s) => s.physical && s.id !== 'test-bench floor');
const n = lab.world.colliders.len();
const {parts, collision} = buildPartViews(lab.shapes);
assert.equal(lab.world.colliders.len(), n, 'visual geometry must not change colliders');
assert.equal(collision.children.length, physical.length);
physical.forEach((s, i) => {
  const o = collision.children[i];
  assert.deepEqual(o.position.toArray(), s.p);
  const q = o.geometry.parameters;
  assert.deepEqual([q.width, q.height, q.depth], s.size);
  const [yaw, roll] = s.rotation ?? [0, s.rot ?? 0];
  const rotation = new THREE.Quaternion().setFromEuler(new THREE.Euler(0, yaw, roll, 'YXZ'));
  assert.ok(rotation.angleTo(o.quaternion) < 1e-7);
});
assert.ok(
  parts.children.some((o) => o.isGroup && o.children.length > 4),
  'recognizable hollow support',
);
assert.equal(collision.visible, false);

for (const id of ['M-56', 'B-01', 'T-17']) {
  const shapes = lab.shapes.filter((s) => s.kind === 'box' && s.id.startsWith(id));
  const skin = partSkin(id, null, shapes);
  const source = parts.children.filter((o) => o.name.startsWith(id) && o.name !== id);
  assert.equal(source.length, skin.children.length);
  for (const [i, child] of skin.children.entries()) {
    const bounds = new THREE.Box3().setFromObject(child);
    const original = new THREE.Box3().setFromObject(source[i]);
    assert.equal(source[i].name, child.name);
    assert.ok(bounds.equals(original));
  }
  skin.traverse((o) => {
    if (!o.isMesh) return;
    assert.ok(o.geometry.attributes.uv);
    assert.equal(o.material.bumpMap.name, 'ABS grain');
    if (id === 'M-56' && o.name === 'Direction tape') assert.ok(o.material.map);
    else if (id === 'M-56') {
      assert.ok(o.material.transparent && o.material.opacity < 1);
      assert.equal(o.material.depthWrite, false);
    }
  });
}
lab.free();

// The loops are render geometry. Query their triangles at each real
// simulator step without giving them a collision or steering role.
function buckles(skin, radius) {
  skin.updateMatrixWorld();
  return skin.children
    .filter((o) => o.name.includes('mounting clip'))
    .map((clip) => {
      const bounds = new THREE.Box3().setFromObject(clip).expandByScalar(radius);
      const faces = [];
      clip.traverse((o) => {
        if (!o.isMesh) return;
        const g = o.geometry.index ? o.geometry.toNonIndexed() : o.geometry;
        const p = g.attributes.position;
        for (let k = 0; k < p.count; k += 3) {
          const tri = new THREE.Triangle().setFromAttributeAndIndices(p, k, k + 1, k + 2);
          for (const pt of [tri.a, tri.b, tri.c]) pt.applyMatrix4(o.matrixWorld);
          faces.push(tri);
        }
      });
      return {bounds, faces, clearance: Infinity};
    });
}
const point = new THREE.Vector3(),
  closest = new THREE.Vector3();
function observe(clips, radius) {
  for (const clip of clips)
    if (clip.bounds.containsPoint(point)) {
      for (const face of clip.faces) {
        face.closestPointToPoint(point, closest);
        clip.clearance = Math.min(clip.clearance, closest.distanceTo(point) - radius);
      }
    }
}
const clips = buckles(parts, RADIUS);
assert.equal(clips.length, 2);
let isolated = Infinity,
  count = 0;
for (const material of ['ordinary', 'metal'])
  for (const speed of localSpeeds)
    for (const offset of localOffsets) {
      const test = fixture();
      test.field = center.field;
      test.sigma = center.sigma;
      assert.ok(test.drop(material, speed, offset));
      for (const clip of clips) clip.clearance = Infinity;
      for (let tick = 0; tick < 260; tick++) {
        point.copy(test.balls[0].body.translation()).multiplyScalar(1 / PITCH);
        observe(clips, RADIUS);
        test.step();
      }
      assert.ok(Number.isFinite(clips[0].clearance));
      assert.equal(Number.isFinite(clips[1].clearance), material === 'metal');
      isolated = Math.min(isolated, ...clips.map((c) => c.clearance));
      test.free();
      count++;
    }
assert.ok(isolated > 0, 'marble intersects a display buckle');
console.log(
  'PASS: ' +
    physical.length +
    ' untouched colliders, three matching leaves and ' +
    count +
    ' inlet trials. Minimum sampled buckle clearance ' +
    isolated.toFixed(4) +
    ' cells.',
);

// The shared rig both translates and rotates the sorter. Exercise the
// barrel and both M-08 branches with two successive pairs per world.
for (const [create, bit] of [
  [createSharedPhysics, 0],
  [createBranchPhysics, 0],
  [createBranchPhysics, 1],
]) {
  const rig = await create({bit});
  try {
    const probes = rig.board.children
      .filter((c) => c.kind === 'M-56')
      .flatMap(({id}) => {
        const skin = partSkin('M-56', null, rig.display[id]);
        const {position, rotation} = rig.transforms[id];
        skin.position.fromArray(position);
        skin.quaternion.fromArray(rotation);
        return buckles(skin, rig.radius);
      });
    assert.equal(probes.length, create === createSharedPhysics ? 2 : 4);
    for (const m of 'BCCB') {
      rig.drop(m, 'in');
      while (rig.status === 'running') {
        rig.step();
        for (const ball of rig.snapshot().balls) {
          point.fromArray(ball.position);
          observe(probes, rig.radius);
        }
      }
      assert.notEqual(rig.status, 'fail');
    }
    assert.equal(rig.status, 'pass');
    assert.ok(probes.every((p) => Number.isFinite(p.clearance) && p.clearance > 0));
    const clearance = Math.min(...probes.map((p) => p.clearance));
    console.log(
      'PASS',
      rig.board.id,
      bit,
      'BCCB minimum sampled clearance',
      clearance.toFixed(4),
      'cells.',
    );
  } finally {
    rig.dispose();
  }
}
