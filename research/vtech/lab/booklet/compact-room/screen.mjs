import R from '@dimforge/rapier3d-compat';
import assert from 'node:assert/strict';
import {barrelFeed} from '../m18/feed.mjs';
import {installPower} from '../shared-physics/power.mjs';
import {createRoomPhysics} from '../shared-physics/room.mjs';
import {clearance} from '../loop/clearance.mjs';
import {stack} from './index.mjs';

// Read back every contact surface of the core and stack at rest. The core
// is one owner here. This screen tests return vs core and return vs return,
// excluding intersections internal to a single leaf or within the old core.
export async function screen(rig, bit) {
  const core = [];
  const sample = await createRoomPhysics({
    bit,
    feed: barrelFeed({x: -0.004, y: 0.072, leftExtension: 0.04}),
    install(world, parts) {
      const result = installPower(world, parts, stack);
      // mountRoute appends one collider per return body after all merges.
      const n = world.colliders.len() - result.returnExp.bodies.length;
      let index = 0;
      world.forEachCollider((c) => {
        if (index++ >= n || c.isSensor()) return;
        const shape =
          c.shapeType() === R.ShapeType.Cuboid
            ? {kind: 'box', size: Object.values(c.halfExtents()).map((x) => x * 2)}
            : {kind: 'trimesh', vertices: Array.from(c.vertices()), indices: Array.from(c.indices())};
        core.push({
          owner: 'core',
          id: 'core-' + index,
          shape,
          position: Object.values(c.translation()),
          rotation: Object.values(c.rotation()),
        });
      });
      return result;
    },
  });
  try {
    assert.deepEqual(sample.returnExp, rig.returnExp);
    assert.equal(core.length, 173);
    const hits = clearance({
      bodies: [...rig.returnExp.bodies, ...core],
      connections: rig.routes.flatMap((r) => r.exp.connections),
    });
    assert.deepEqual(hits, []);
  } finally {
    sample.dispose();
  }
}
