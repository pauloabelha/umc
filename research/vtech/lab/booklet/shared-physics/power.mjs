import {compactBanks} from '../compact-room/bank.mjs';
import {makeH} from '../returns/helper-route.mjs';
import {liftRoute, mountRoute} from '../returns/lift.mjs';
import {installStack} from '../returns/stack.mjs';
import {helperRoute} from './helper.mjs';
import {metres} from './sorter.mjs';

export function installPower(
  world,
  {d, phases, m3},
  {
    compact = false,
    dx = 0.13,
    dy = 0.14,
    offset = -0.025,
    lower = 0.03,
    bend = 0.09,
    delay = 0,
    cut = null,
    lead = 0.3,
    cLead = 0.4,
    finalBend = 0.16,
  } = {},
) {
  const stack = installStack(world, metres(m3.neck), {dx, dy, cut, offset, lower});
  const lip = (index, side) => {
    const p = stack[index].entry(side, 0, 0.155);
    p[1] -= 0.01;
    return p;
  };
  const c = lip(0, 1);
  const s0 = lip(1, 1);
  const s1 = metres(m3.neck);
  s1[0] += 0.155;
  s1[1] += 0.1;
  if (!compact) {
    c[2] += 0.0125;
    s0[0] += 0.0125;
    s1[2] -= 0.0125;
  }
  const routes = compact
    ? compactBanks({d, phases, metres, c, s0, s1, h: lip(1, -1)})
    : [
        {
          port: 'C.return',
          exp: liftRoute(phases.records.find((r) => r.id === 'C').d.ports.left, c, {
            id: 'C',
            count: 13,
            lead: cLead,
            bend: 0.08,
            finalBend,
          }),
        },
        {port: 'S0.helper', exp: helperRoute(0, metres(d.sorters[0].ports.helper), s0, {bend})},
        {port: 'S1.helper', exp: helperRoute(1, metres(d.sorters[1].ports.helper), s1, {bend})},
        {
          port: 'H.return',
          exp: makeH(phases.records.find((r) => r.id === 'H').d.ports.right, lip(1, -1), {lead}),
        },
      ];
  return mountBanks(world, stack, routes, {delay, cut});
}

export function mountBanks(world, stack, routes, {delay = 0, cut = null}) {
  const motors = routes.map(({exp}) => mountRoute(world, exp, {delay, cut}));
  const drives = motors.flatMap((m) => m.drives);
  const returnExp = {
    parts: routes.flatMap((r) => r.exp.parts).filter((p) => p.id !== cut),
    bodies: routes.flatMap((r) => r.exp.bodies).filter((b) => b.owner !== cut),
    entry: routes[0].exp.entry,
  };
  return {
    stack,
    routes,
    returnExp,
    connected: routes.map((r) => r.port),
    advance(t) {
      for (const m of motors) m.advance(t);
    },
    mechanisms() {
      return drives.map(({body, id}) => ({
        id,
        position: Object.values(body.translation()),
        rotation: Object.values(body.rotation()),
      }));
    },
    release(offset) {
      return {position: stack[0].entry(-1, offset * 0.04, 0.14)};
    },
    crossing(prev, q) {
      for (const {id, origin} of stack) {
        const [x, y, z] = origin;
        if (
          prev[1] * 0.04 >= y &&
          q[1] * 0.04 < y &&
          Math.hypot(q[0] * 0.04 - x, q[2] * 0.04 - z) < 0.023
        )
          return id + '.out';
      }
    },
  };
}
