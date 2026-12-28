import {drivePose} from '../../../../../src/geometry/transforms.js';
import {routeBuilder} from './route.mjs';
import {boxes} from '../loop/dynamics.mjs';
import R from '@dimforge/rapier3d-compat';

// Starting along +Z at the phase rail, return along −X into an approach.
// Every wheel and seam comes directly from Loop. All dimensions are SI.
export function liftRoute(
  from,
  to,
  {id = 'C', bend = 0.09, finalBend = bend, count = 13, lead = 0} = {},
) {
  const path = routeBuilder(id, from, -Math.PI / 2, bend);
  if (lead) path.straight('lead', lead);
  path.lift(count);
  path.turn(1, 1);
  path.straight('cross', path.x - to[0] - bend - finalBend);
  path.turn(2, 1);
  path.descend('back', path.z - to[2] - finalBend, path.y - to[1]);
  path.turn(3, -1, finalBend);
  return path.finish(to);
}
const quat = ([x, y, z, w]) => ({x, y, z, w});
export function mountRoute(world, route, {delay = 0, cut = null} = {}) {
  const drives = [],
    fixed = world.createRigidBody(R.RigidBodyDesc.fixed());
  for (const b of route.bodies) {
    if (b.owner === cut) continue;
    const s = b.shape.kind === 'compound' ? boxes(b.shape.children) : b.shape;
    const c =
      s.kind === 'box'
        ? R.ColliderDesc.cuboid(...s.size.map((x) => x / 2))
        : R.ColliderDesc.trimesh(
            Float32Array.from(s.vertices),
            Uint32Array.from(s.indices),
            R.TriMeshFlags.FIX_INTERNAL_EDGES,
          );
    let body = fixed;
    if (b.drive) {
      const pose = drivePose(b.drive, delay);
      body = world.createRigidBody(
        R.RigidBodyDesc.kinematicPositionBased()
          .setTranslation(...pose.position)
          .setRotation(quat(pose.rotation)),
      );
      drives.push({id: b.id, body, drive: b.drive});
    } else c.setTranslation(...b.position).setRotation(quat(b.rotation));
    world.createCollider(c.setFriction(b.friction).setRestitution(b.restitution), body);
  }
  return {
    drives,
    advance(t) {
      for (const d of drives)
        d.body.setNextKinematicRotation(quat(drivePose(d.drive, t + delay).rotation));
    },
  };
}
