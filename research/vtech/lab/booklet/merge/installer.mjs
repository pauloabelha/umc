// A merge can be mounted in a larger world. All installation and inlet
// coordinates are in metres. Geometry for the viewer uses 40 mm cells.
import R from '@dimforge/rapier3d-compat';
import {m03CollectorModel, t10SpiralModel} from '../../m03-t10-model.mjs';
import {channel} from '../../../../../src/components/channel.js';
import {add, yawVector, yawRotation, multiply} from '../../../../../src/geometry/transforms.js';

export function installMerge(
  world,
  {
    id = 'merge4',
    origin = [0, 0, 0],
    yaw = 0,
    cut = null,
    omitRail = null,
    railHeight = 0.075,
    railDistance = 0.048,
    railSlope = 0.025,
    spiralShift = -0.015,
    funnelFriction = 0.2,
    boundaryOnly = true,
    continuous = false,
    leftExtension = 0,
  } = {},
) {
  const fixed = world.createRigidBody(R.RigidBodyDesc.fixed()),
    shapes = [];
  const point = (v) => add(origin, yawVector(v, yaw));
  function collider(shape, local, q, color, owner, friction) {
    if (shape.kind === 'compound') {
      for (const ch of shape.children)
        collider(ch.shape, add(local, ch.position), ch.rotation, color, owner, friction);
      return;
    }
    const position = point(local),
      rotation = multiply(yawRotation(yaw), q);
    let d;
    if (shape.kind === 'box') d = R.ColliderDesc.cuboid(...shape.size.map((x) => x / 2));
    else if (shape.kind === 'trimesh')
      d = R.ColliderDesc.trimesh(
        Float32Array.from(shape.vertices),
        Uint32Array.from(shape.indices),
        R.TriMeshFlags.FIX_INTERNAL_EDGES,
      );
    else throw Error(shape.kind);
    d.setTranslation(...position)
      .setRotation({x: rotation[0], y: rotation[1], z: rotation[2], w: rotation[3]})
      .setFriction(friction)
      .setRestitution(0);
    world.createCollider(d, fixed);
    shapes.push({shape, position, rotation, color, owner});
  }
  function component(def, name, offset = [0, 0, 0], friction) {
    for (const b of def.physical(name).bodies)
      collider(
        continuous ? b.shape : (b.collisionShape ?? b.shape),
        add(b.position, offset),
        b.rotation,
        b.color,
        name,
        friction ?? b.friction ?? 0.2,
      );
  }
  if (cut !== 'bowl') component(m03CollectorModel(), 'M-03', [0, 0, 0], funnelFriction);
  if (!boundaryOnly) component(t10SpiralModel(), 'T-10', [0, spiralShift, 0]);
  for (const s of [-1, 1]) {
    const side = s < 0 ? 'left' : 'right';
    const points = [
      [s * 0.155, railHeight + railSlope, 0],
      [s * railDistance, railHeight, 0],
    ];
    // Optional longer uphill capture at one handoff. Keep the original
    // channel, wall section, slope and lower seam unchanged.
    if (s < 0 && leftExtension > 0)
      points.unshift([
        -0.155 - leftExtension,
        railHeight + railSlope * (1 + leftExtension / (0.155 - railDistance)),
        0,
      ]);
    if (s !== omitRail && cut !== side)
      component(
        channel({
          name: 'Ramp',
          points,
          width: 0.035,
          wallHeight: 0.023,
          thickness: 0.004,
          color: '#2863bb',
        }),
        side + ' T-08',
      );
  }
  const cells = (v) => v?.map((x) => x / 0.04);
  const geometry = shapes.map(({owner, color, position, rotation, shape}) => ({
    id: id + '/' + (owner === 'M-03' ? 'bowl' : owner.split(' ')[0]),
    color,
    position: cells(position),
    rotation,
    size: cells(shape.size),
    vertices: cells(shape.vertices),
    indices: shape.indices,
  }));
  return {
    shapes,
    geometry,
    entry: (side, offset = 0, feed = 0.14) =>
      point([side * feed, railHeight + railSlope + 0.01, offset]),
  };
}
