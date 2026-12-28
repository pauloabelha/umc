// Place each intact installation exactly once, before advancing the world.
// Every point on a room's public boundary is measured in its local frame.
import {createJointRoom, center} from '../joint-room/bank.mjs';
import {metres, cells, xyz} from '../shared-physics/sorter.mjs';
export const add = (a, b) => a.map((x, i) => x + b[i]);
export const sub = (a, b) => a.map((x, i) => x - b[i]);
const vec = ([x, y, z]) => ({x, y, z});
export async function placeRoom(world, id, bit, offset, {cut, barrel, throat, delay = 0} = {}) {
  const previous = new Set();
  world.forEachRigidBody((b) => previous.add(b.handle));
  const local = await createJointRoom({
    ...center,
    bit,
    optimize: true,
    world,
    cut: cut?.startsWith(id + '/') ? cut.slice(id.length + 1) : null,
    barrel,
    throat,
    delay,
  });
  const {b, d, phases, m3, m4, transport, sorters} = local.station;
  if (offset.some(Boolean)) {
    world.forEachRigidBody((body) => {
      if (previous.has(body.handle)) return;
      const pos = vec(add(xyz(body), offset));
      body.setTranslation(pos, true);
      if (body.isKinematic()) body.setNextKinematicTranslation(pos);
    });
    for (const s of sorters) s.translateField(offset);
  }
  const localCells = (p) => cells(sub(p, offset));
  const snapshot = () => {
    const pose = local.snapshot();
    const shift = cells(offset);
    for (const [key, v] of Object.entries(pose.poses)) v.position = sub(v.position, shift);
    for (const body of pose.mechanisms) body.position = sub(body.position, offset);
    return pose;
  };
  const control = (i) => add(metres(d.sorters[i].ports.control), offset);
  const lip = transport.stack[0].entry(-1, 0, 0.155);
  lip[1] -= 0.01;
  const ports = {
    0: control(0),
    1: control(1),
    Lexit: add(phases.records.find((r) => r.id === 'C').d.ports.right, offset),
    S: add(add(m4.origin, [0, 0.1, 0.155]), offset),
    L: add(lip, offset),
  };
  const release = (port, delta = 0) => {
    const {position, velocity} =
      port === 'helper'
        ? m3.release('right')
        : port === 'L'
          ? transport.release(delta)
          : m4.release('left', delta);
    return {position: add(position, offset), velocity};
  };
  return {...local, id, bit, offset, ports, release, localCells, snapshot};
}
