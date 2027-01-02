// The board's actual M-08 in a shared Rapier world. All placements, socket
// coordinates and collider vertices are SI. The mechanism view uses 40 mm.
import R from '@dimforge/rapier3d-compat';
import {bitModule, funnel as inlet, u} from '../m08/assembly.mjs';
import {installRocker, modelGeometry} from '../m08/dynamics.mjs';
import {PITCH} from '../../m56/catalog.mjs';

const cells = (p) => p.map((x) => x / PITCH);

export function installBit(
  world,
  {id = 'D', bit = 0, origin = [0, 0, 0], funnel = true, cut = null} = {},
) {
  const def = bitModule(bit, funnel ? undefined : modelGeometry.entry[1]);
  const bowl = inlet();
  const net = def.physical(id).bodies;
  if (funnel) net.push(...bowl.physical(id + '-bowl').bodies);
  const xyz = (p) => p.map((x, i) => x + origin[i]);
  const pivot = net.find((b) => b.motion === 'dynamic').position;
  const rocker = installRocker(
    world,
    xyz(pivot).map((x) => x / u),
    bit,
  );
  const fixed = world.createRigidBody(R.RigidBodyDesc.fixed().setTranslation(...origin));
  const geometry = [],
    bodies = [];
  for (const body of net) {
    const {shape, position, rotation, color} = body;
    if (body.id === id + '/rail' + (cut === 'left' ? -1 : cut === 'right' ? 1 : 0)) continue;
    bodies.push(body);
    if (body.motion === 'dynamic') {
      for (const c of shape.children)
        geometry.push({
          id: body.id,
          moving: true,
          position: cells(c.position),
          rotation: c.rotation,
          size: cells(c.shape.size),
          color,
        });
      continue;
    }
    const desc =
      shape.kind === 'box'
        ? R.ColliderDesc.cuboid(...shape.size.map((x) => x / 2))
        : R.ColliderDesc.trimesh(
            new Float32Array(shape.vertices),
            new Uint32Array(shape.indices),
            R.TriMeshFlags.FIX_INTERNAL_EDGES,
          );
    world.createCollider(
      desc
        .setTranslation(...position)
        .setFriction(body.friction)
        .setRestitution(body.restitution),
      fixed,
    );
    geometry.push({
      id: body.id,
      position: cells(xyz(position)),
      rotation,
      color,
      size: shape.size && cells(shape.size),
      vertices: shape.vertices && cells(shape.vertices),
      indices: shape.indices,
    });
  }
  const angle = () => {
    const q = rocker.rotation();
    return 2 * Math.atan2(q.z, q.w);
  };
  return {
    rocker,
    geometry,
    bodies,
    angle,
    pose: () => Number(angle() < 0),
    frames:Object.fromEntries(['left','right'].map(name=>[name,{...def.ports[name],position:xyz(def.ports[name].position)}])),
    ports: {
      entry: xyz(funnel ? bowl.ports.drop.position : def.ports.in.position),
      left: xyz(def.ports.left.position),
      right: xyz(def.ports.right.position),
    },
  };
}
