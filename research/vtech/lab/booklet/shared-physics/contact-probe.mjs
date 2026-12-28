import {createRoomPhysics} from './room.mjs';
import {barrelFeed} from '../m18/feed.mjs';
import {installPower} from './power.mjs';
const y = Number(process.argv[2] ?? '.072');
let world, b;
const rig = await createRoomPhysics({
  bit: 1,
  feed: barrelFeed({x: -0.004, y, leftExtension: 0.04}),
  install: (w, parts) => {
    world = w;
    b = parts.b;
    return installPower(w, parts);
  },
});
console.log(JSON.stringify({y, origin: b.origin, geometry: b.geometry.filter((v) => v.moving)}));
let call = 0;
for (const key of ['helper', ...'SLSLSSLL']) {
  rig.drop(call ? 'C' : 'B', key);
  let c,
    logUntil = -1,
    n = 0;
  world.forEachRigidBody((o) => {
    if (o.isDynamic() && o.numColliders() === 1 && Math.abs(o.mass() - (call ? 0.004 : 0.002)) < 1e-6)
      c = o;
  });
  if (!c) throw new Error('Cannot identify ball');
  const cb = c.collider(0);
  while (rig.status === 'running') {
    rig.step();
    for (const e of rig.events.slice(n))
      if (e.port === 'merge3.out' && e.material === (call ? 'C' : 'B')) logUntil = e.tick + 280;
    n = rig.events.length;
    if (rig.tick <= logUntil && c.isValid()) {
      const hit = [];
      world.contactPairsWith(cb, (other) => {
        const name = other.parent().handle === b.mover.handle ? 'tray' : 'other';
        world.contactPair(cb, other, (m) => {
          for (let i = 0; i < m.numContacts(); i++)
            if (m.contactImpulse(i) > 0)
              hit.push({
                name,
                local: Object.values(other.translationWrtParent()),
                impulse: m.contactImpulse(i),
              });
        });
      });
      const mm = Object.values(c.translation()).map((q, i) => q * 1000 - b.origin[i] * 40);
      console.log(
        JSON.stringify({call, t: rig.tick, mm, v: Object.values(c.linvel()), angle: b.angle(), hit}),
      );
    }
  }
  console.log(JSON.stringify({call, record: rig.history.at(-1)}));
  if (rig.status === 'fail') break;
  call++;
}
rig.dispose();
