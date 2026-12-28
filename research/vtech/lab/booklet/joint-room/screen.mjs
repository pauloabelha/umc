// Read the mounted Rapier surfaces, including the actual shaft phase.
// Test return vs return, return vs core, plus the modified merge2 → merge3
// handoff inside the core. No conclusion about housings or swept volumes.
import R from '@dimforge/rapier3d-compat';
import assert from 'node:assert/strict';
import {clearance, triangles} from '../loop/clearance.mjs';
import {metres} from '../shared-physics/sorter.mjs';
import {createJointRoom} from './bank.mjs';

export function contactSurface(c, id, owner) {
  const type = c.shapeType();
  assert(type === R.ShapeType.Cuboid || type === R.ShapeType.TriMesh);
  const shape =
    type === R.ShapeType.Cuboid
      ? {kind: 'box', size: Object.values(c.halfExtents()).map((v) => v * 2)}
      : {kind: 'trimesh', vertices: Array.from(c.vertices()), indices: Array.from(c.indices())};
  return {
    id,
    owner,
    shape,
    position: Object.values(c.translation()),
    rotation: Object.values(c.rotation()),
  };
}

// Geometry is converted to float32 by the solver. Preserve the raw
// crossings at coincident socket planes, separately from interferences.
// The overlap along one world axis bounds separation required on that axis.
export function classify(bodies, connections) {
  const hits = [],
    seams = [];
  const byId = new Map(bodies.map((b) => [b.id, b]));
  const axes = ['x', 'y', 'z'];
  for (const hit of clearance({bodies, connections})) {
    if (hit.adjacent) {
      const [a, b] = [hit.a, hit.b].map((id) => triangles(byId.get(id)).bounds);
      const overlap = Math.min(
        ...axes.map((axis) => Math.min(a.max[axis], b.max[axis]) - Math.max(a.min[axis], b.min[axis])),
      );
      if (overlap < 1e-7) {
        seams.push({...hit, overlap});
        continue;
      }
    }
    hits.push(hit);
  }
  return {hits, seams};
}

export async function screenReport(options = {}) {
  let result;
  const room = await createJointRoom({
    ...options,
    onInstall(world, {m3}, {returnExp, stack, routes}) {
      // Fixed collectors are installed last in the core, then a collider
      // per transport body. Check collector origins against measured poses
      // before using those labels to identify the pair under test.
      const mounted = [];
      world.forEachCollider((c) => {
        if (!c.isSensor()) mounted.push(c);
      });
      const first = mounted.length - returnExp.bodies.length;
      const collectors = [...m3.geometry, ...stack.flatMap((s) => s.geometry)];
      const bodies = mounted.map((c, i) => {
        const part = returnExp.bodies[i - first];
        return contactSurface(c, part?.id ?? 'core-' + i, part?.owner ?? 'core');
      });
      const pair = [];
      for (const [i, part] of collectors.entries()) {
        const body = bodies[first - collectors.length + i];
        assert(metres(part.position).every((v, j) => Math.abs(v - body.position[j]) < 1e-6));
        const owner = part.id.split('/')[0];
        if (owner === 'merge2' || owner === 'merge3') pair.push({...body, owner, id: part.id});
      }
      assert.equal(new Set(pair.map((p) => p.owner)).size, 2);
      const connections = routes.flatMap(({exp, join}) => {
        const links = [...exp.connections];
        if (join)
          links.push({
            from: {component: join.id, port: 'out'},
            to: {component: exp.parts[0].id, port: 'in'},
          });
        return links;
      });
      const {hits, seams} = classify(bodies, connections);
      // Repeat the returns at the source precision and zero shaft phase.
      // Do not excuse a design overlap as floating point quantization.
      const design = clearance({bodies: returnExp.bodies, connections});
      for (const hit of design) hits.push({...hit, source: true});
      hits.push(...clearance({bodies: pair, connections: []}));
      result = {core: first, returns: bodies.length - first, hits, seams};
    },
  });
  room.dispose();
  return result;
}

export async function screen(options) {
  return (await screenReport(options)).hits;
}

export function* placements() {
  for (const bit of [0, 1]) {
    for (const drop of [0, 0.06, 0.12]) {
      yield {bit, paired: false, s: {drop}};
      for (const length of [0.54, 0.6, 0.66]) yield {bit, paired: true, s: {drop}, p: {length}};
    }
    for (const neck of [0.065, 0.066, 0.067])
      for (const dy of [0.12, 0.124, 0.128]) yield {bit, swapped: true, neck, dy, x: -0.004};
    for (const neck of [0.065, 0.066, 0.067])
      for (const x of [-0.006, -0.008, -0.01]) yield {bit, swapped: true, neck, dy: 0.124, x};
    for (const neck of [0.065, 0.066, 0.067]) yield {bit, swapped: true, neck, dy: 0.124, x: -0.012};
  }
}

if (process.argv[1]?.endsWith('/joint-room/screen.mjs'))
  for (const options of placements())
    console.log(JSON.stringify({options, ...(await screenReport(options))}));
