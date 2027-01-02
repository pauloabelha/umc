// Place each intact installation exactly once, before advancing the world.
// Every point on a room's public boundary is measured in its local frame.
import {createSharedRoom} from '../joint-room/bank.mjs';
import {metres, cells, xyz} from '../shared-physics/sorter.mjs';
export const add = (a, b) => a.map((x, i) => x + b[i]);
export const sub = (a, b) => a.map((x, i) => x - b[i]);
const vec = ([x, y, z]) => ({x, y, z});
export async function placeRoom(world, id, bit, offset, {cut, barrel, throat, delay = 0} = {}) {
  const previous = new Set();
  world.forEachRigidBody((b) => previous.add(b.handle));
  const local = await createSharedRoom(bit, {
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
  const actualFrames={
    0:d.sorters[0].frames.control,
    1:d.sorters[1].frames.control,
    Lexit:phases.records.find(r=>r.id==='C').d.frames.right,
    S:m4.frames.left,
    L:transport.stack[0].frames.left,
  };
  const frames={};
  for(const [port,frame] of Object.entries(actualFrames)){
    if(!frame)continue; // A deliberately cut inlet has no physical frame.
    const position=add(frame.position,offset);
    // A capture fixture's injection point must not stand in for a displaced
    // real mouth (e.g. an extended approach). Keep such a frame unresolved.
    if(position.every((v,i)=>Math.abs(v-ports[port][i])<1e-8))
      frames[port]={...frame,position};
  }
  const release = (port, delta = 0) => {
    const {position, velocity} =
      port === 'helper'
        ? m3.release('right')
        : port === 'L'
          ? transport.release(delta)
          : m4.release('left', delta);
    return {position: add(position, offset), velocity};
  };
  return {...local, id, bit, offset, ports, frames, release, localCells, snapshot};
}
