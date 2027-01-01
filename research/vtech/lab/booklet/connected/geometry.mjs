// Check the actual installed contact surfaces prior to admission. Each room
// is one owner here. Its internal returns have a separate joint-room screen.
import assert from 'node:assert/strict';
import {buildBoard} from './board.mjs';
import {contactSurface, classify} from '../joint-room/screen.mjs';
import {triangles} from '../loop/clearance.mjs';

export async function screen(word, opts = {}, builder = buildBoard) {
  assert(!opts.cut && !opts.semantic);
  let result;
  const rig = await builder(word, {
    ...opts,
    onInstall(w, {links, rooms}) {
      w.propagateModifiedBodyPositionsToColliders();
      const all = [];
      w.forEachCollider((c) => {
        if (!c.isSensor()) all.push(c);
      });
      const route = links.flatMap((l) => l.exp.bodies);
      const n = (all.length - route.length) / rooms.length;
      assert(Number.isInteger(n) && n > 0);
      const bodies = all.map((c, i) => {
        const part = route[i - n * rooms.length];
        const r = rooms[Math.floor(i / n)];
        const ret = r?.returnExp.bodies[(i % n) - (n - r.returnExp.bodies.length)];
        const b = contactSurface(c, part?.id ?? r.id + '/' + (ret?.id ?? i % n), part?.owner ?? r.id);
        // Verify the collider order before using the ownership labels.
        if (part || ret) {
          const expected = (part ?? ret).position;
          assert(
            expected.every((v, j) => Math.abs(v + (r?.offset[j] ?? 0) - b.position[j]) < 1e-6),
            b.id,
          );
        }
        return b;
      });
      const connections = links.flatMap((l) => l.exp.connections);
      const bounds = bodies.map((b) => triangles(b).bounds);
      const size = ['x', 'z', 'y'].map(
        (axis) =>
          Math.max(...bounds.map((b) => b.max[axis])) - Math.min(...bounds.map((b) => b.min[axis])),
      );
      result = {size, contacts: bodies.length, ...classify(bodies, connections)};
    },
  });
  rig.dispose();
  return result;
}
if (process.argv[1]?.endsWith('/connected/geometry.mjs')) {
  const options = process.argv[2]
    ? [JSON.parse(process.argv[2])]
    : [
        ...[0.8, 0.83, 0.86].map((loop) => ({loop})),
        ...[0.12, 0.135, 0.15].map((last) => ({last})),
        {delay: 0.25},
        {delay: -0.25},
        {lead: 0.13, loop: 0.33, elbow: 0.105},
      ];
  for (const opts of options) console.log(JSON.stringify({opts, ...(await screen(0, opts))}));
}
