import assert from 'node:assert/strict';
import test from 'node:test';
import {Quaternion, Vector3} from 'three';
import {ferry} from '../src/components/ferry.js';
import {cubeWheel} from '../research/vtech/lab/booklet/compact/wheel.mjs';

function corners(wall, rotor) {
  const points = [];
  for (const z of [1, -1])
    for (const x of [-1, 1])
      for (const y of [-1, 1])
        points.push(
          new Vector3(x, y, z)
            .multiply(new Vector3(...wall.shape.size))
            .multiplyScalar(0.5)
            .applyQuaternion(new Quaternion(...wall.rotation))
            .add(new Vector3(...wall.position))
            .sub(new Vector3(...rotor.position))
            .applyQuaternion(new Quaternion(...rotor.rotation).invert()),
        );
  return points;
}

for (const [make, gap] of [
  [ferry, 0.012],
  [cubeWheel, 0.01],
]) {
  test('Wheel inlet relieves only the motion side, gap ' + gap * 1000 + ' mm', () => {
    const current = make({clearance: gap}),
      legacy = make({clearance: null});
    assert.deepEqual(current.ports, legacy.ports);
    const bodies = (c) => c.physical('W').bodies;
    const changed = (b) => b.id === 'W/in-wall-1';
    const rotor = bodies(current).find((b) => b.drive);
    assert(rotor.drive.angularSpeed < 0);
    assert.deepEqual(
      bodies(current).filter((b) => !changed(b)),
      bodies(legacy).filter((b) => !changed(b)),
    );
    const points = (c) => corners(bodies(c).find(changed), rotor);
    const installed = points(current),
      old = points(legacy);
    const axialGap = Math.min(...installed.map((p) => p.z)) - rotor.visual.depth / 2;
    assert(Math.abs(axialGap - gap) < 1e-12);
    assert(Math.abs(current.evidence.dimensions.inletClearance - gap) < 1e-12);
    for (let i = 0; i < 4; i++) {
      assert(installed[i].distanceTo(old[i]) < 1e-12);
      assert(installed[i + 4].z > old[i + 4].z);
    }
    for (const clearance of [NaN, Infinity, 0, -0.001, 0.0216])
      assert.throws(() => make({clearance}), /clearance/);
  });
}

test('Use relief only on the three-level wheel until the short mounting qualifies', () => {
  assert.deepEqual(cubeWheel().physical('W'), cubeWheel({clearance: 0.01}).physical('W'));
  assert.deepEqual(ferry().physical('W'), ferry({clearance: null}).physical('W'));
});
