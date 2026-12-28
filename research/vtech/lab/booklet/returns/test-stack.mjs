import {buildBarrel, createWorld, admit, advance} from '../shared-physics/components.mjs';
import {barrelFeed} from '../m18/feed.mjs';
import {metres, localPosition} from '../shared-physics/sorter.mjs';
import {installStack} from './stack.mjs';
import {initPhysics} from '../../m56/physics.mjs';
import {elaborateRoom} from '../../../papers/umc-course/engine/room-topology.mjs';

await initPhysics();
const upper = elaborateRoom().routes.filter(({to}) => /^merge[01]\./.test(to));
function test(x, dx, dy, {from, to}) {
  const world = createWorld();
  try {
    const source = buildBarrel(world);
    const m3 = barrelFeed({x})(world, source);
    const stack = installStack(world, metres(m3.neck), {dx, dy});
    const [id, side] = to.split('.');
    const first = id === 'merge0' ? 'C' : 'B';
    const start = stack.find((m) => m.id === id);
    const ball = admit(world, first, start.entry(side === 'left' ? -1 : 1));
    const events = [];
    let tick = 0;
    while (tick < 3200) {
      tick++;
      advance(world, [ball], source.sorters);
      const q = localPosition(ball.body);
      m3.observe(ball, ball.prev, q, tick);
      for (const {
        id,
        origin: [a, b, c],
      } of stack) {
        if (
          ball.prev[1] * 0.04 >= b &&
          q[1] * 0.04 < b &&
          Math.hypot(q[0] * 0.04 - a, q[2] * 0.04 - c) < 0.023
        )
          events.push({id, tick, q});
      }
      ball.prev = q;
      if (q[1] < 0) break;
    }
    const angle = source.angle(),
      angularVelocity = source.mover.angvel().z;
    const held = source.held(ball.prev) && Math.abs(angle) < 0.05 && Math.abs(angularVelocity) < 0.15;
    const pass =
      held && events.map((e) => e.id).join(',') === id + ',merge2' && events[1].tick < ball.merge?.tick;
    return {
      x,
      dx,
      dy,
      from,
      to,
      first,
      tick,
      events,
      merge: ball.merge,
      q: ball.prev,
      angle,
      angularVelocity,
      held,
      pass,
    };
  } finally {
    world.free();
  }
}
for (const dx of [0.11, 0.12, 0.13])
  for (const dy of [0.125, 0.135, 0.145])
    for (const x of [-0.02, -0.012, -0.004])
      for (const wire of upper) console.log(JSON.stringify(test(x, dx, dy, wire)));
