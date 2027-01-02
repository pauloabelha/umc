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
    throat,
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
  // Optional centering taper in the final approach. Start downstream
  // of the upper collector. End in a parallel channel, keeping its bed,
  // wall thickness, height, slope and centreline unchanged.
  function tapered(section, width) {
    if (!(width >= 0.023 && width <= 0.035)) throw Error('T-08 width out of bounds');
    const {indices, vertices} = section;
    const last = vertices.slice(-24);
    const v = vertices.slice(0, -24),
      f = indices.slice(0, -48);
    for (const [x, w] of [
      [-0.12, 0.035],
      [-0.08, width],
      [-0.048, width],
    ]) {
      const n = v.length / 3 - 8;
      for (let i = 0; i < 24; i += 3) {
        const z = last[i + 2];
        v.push(
          x,
          last[i + 1] - ((x + 0.048) * railSlope) / (0.155 - railDistance),
          z + (Math.sign(z) * (w - 0.035)) / 2,
        );
      }
      for (let i = 0; i < 8; i++) {
        const a = n + i,
          c = n + ((i + 1) % 8);
        f.push(a, a + 8, c, a + 8, c + 8, c);
      }
    }
    return {...section, vertices: v, indices: f};
  }
  function component(def, name, offset = [0, 0, 0], friction) {
    for (const b of def.physical(name).bodies)
      collider(
        name === 'left T-08' && throat?.rail
          ? tapered(b.shape, throat.rail)
          : continuous
            ? b.shape
            : (b.collisionShape ?? b.shape),
        add(b.position, offset),
        b.rotation,
        b.color,
        name,
        friction ?? b.friction ?? 0.2,
      );
  }
  if (cut !== 'bowl')
    component(
      m03CollectorModel({throat: throat?.rail ? undefined : throat}),
      'M-03',
      [0, 0, 0],
      funnelFriction,
    );
  if (!boundaryOnly) component(t10SpiralModel(), 'T-10', [0, spiralShift, 0]);
  const frames={};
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
    if (s !== omitRail && cut !== side) {
      const rail=channel({
        name: 'Ramp',
        points,
        width: 0.035,
        wallHeight: 0.023,
        thickness: 0.004,
        color: '#2863bb',
      });
      component(rail,side+' T-08');
      const input=rail.ports.in;
      // The actual instantiated approach, including an extended rail if present.
      frames[side]={direction:input.direction,position:point(input.position),
        normal:yawVector(input.normal,yaw),up:yawVector(input.up,yaw)};
    }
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
    frames,
    entry: (side, offset = 0, feed = 0.14) =>
      point([side * feed, railHeight + railSlope + 0.01, offset]),
  };
}
