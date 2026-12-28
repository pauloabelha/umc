// An isolated control return. The terminal of the helper is H.data.
// The very same C sphere must return to the tray through all 13 wheels.
import {liftRoute, mountRoute} from './lift.mjs';
import {installStack} from './stack.mjs';
import {initPhysics, DT} from '../../m56/physics.mjs';
import {buildBarrel, attachPhases, createWorld, admit, advance} from '../shared-physics/components.mjs';
import {barrelFeed} from '../m18/feed.mjs';
import {localPosition, metres} from '../shared-physics/sorter.mjs';
await initPhysics();
function trial(finalBend, cut = null) {
  const world = createWorld();
  try {
    const source = buildBarrel(world),
      sort = source.sorters[0];
    const phases = attachPhases(world, sort);
    const feed = barrelFeed({x: -0.004})(world, source);
    const stack = installStack(world, metres(feed.neck));
    const from = phases.records.find((p) => p.id === 'C').d.ports.left,
      to = stack[0].entry(1, 0, 0.155);
    to[1] -= 0.01;
    to[2] += 0.0125;
    const route = liftRoute(from, to, {count: 13, bend: 0.08, finalBend});
    const wheels = route.parts.filter((p) => p.kind === 'FerryElevator');
    const motor = mountRoute(world, route, {cut});
    const balls = [admit(world, 'B', feed.release('right').position)],
      events = [];
    const mouths = [...stack, {origin: metres(feed.neck), id: 'merge3'}];
    let tick = 0,
      reentry = 0,
      outcome = 'timeout';
    outer: for (tick = 1; tick <= 72000; tick++) {
      if (tick === 1441) balls.push(admit(world, 'C', feed.release('left').position));
      motor.advance(tick * DT);
      advance(world, balls, source.sorters);
      for (const ball of balls) {
        if (!ball.body) continue;
        const p = ball.prev,
          q = localPosition(ball.body);
        ball.prev = q;
        const point = metres(q);
        const visit = (port) => events.push({tick, material: ball.material, port, point});
        const tray = source.crossing(p, q);
        if (tray) visit(tray);
        const exit = sort.observe(p, q, ball.body.linvel());
        if (exit) visit('X.' + (exit === 'far' ? 'control' : 'helper'));
        const phase = phases.crossing(p, q);
        if (phase) visit(phase);
        if (phase === 'H.data') {
          world.removeRigidBody(ball.body);
          ball.body = null;
          continue;
        }
        for (const {
          origin: [x, y, z],
          id,
        } of mouths) {
          if (p[1] * 0.04 >= y && point[1] < y && Math.hypot(point[0] - x, point[2] - z) < 0.023) {
            visit(id + '.out');
            if (id === 'merge3' && tick > 3000) reentry = tick;
          }
        }
        for (const {
          id,
          ports: {
            out: [x, y, z],
          },
        } of wheels) {
          if (
            p[2] * 0.04 < z &&
            point[2] >= z &&
            Math.abs(point[0] - x) < 0.035 &&
            point[1] > y - 0.005 &&
            point[1] < y + 0.036
          )
            visit(id + '.out');
        }
        if (point[1] < -0.35) {
          outcome = 'escape';
          break outer;
        }
      }
      if (reentry && tick === reentry + 1440) {
        const ports = (material) =>
          events
            .filter((e) => e.material === material)
            .map((e) => e.port)
            .join(' ');
        const expected = [
          'merge3.out',
          'B.out',
          'X.control',
          'C.return',
          ...wheels.map((p) => p.id + '.out'),
          'merge0.out',
          'merge2.out',
          'merge3.out',
        ];
        const held =
          source.held(balls[1].prev) &&
          Math.abs(source.angle()) < 0.05 &&
          Math.abs(source.mover.angvel().z) < 0.15;
        outcome =
          ports('B') !== 'merge3.out B.out X.helper H.data' || ports('C') !== expected.join(' ')
            ? 'incomplete passage'
            : held
              ? 'held'
              : 'not rearmed';
        break;
      }
    }
    return {
      finalBend,
      cut,
      tick: Math.min(72000, tick),
      events,
      positions: balls.map((b) => metres(b.prev)),
      angle: source.angle(),
      angularVelocity: source.mover.angvel().z,
      outcome,
    };
  } finally {
    world.free();
  }
}
for (const [r, cut] of [[0.155], [0.16], [0.17], [0.16, 'C-lift1']]) {
  if (!process.argv[2] || (cut ?? String(r)) === process.argv[2])
    console.log(JSON.stringify(trial(r, cut)));
}
