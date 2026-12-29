import {mounting, returnPorts, search, profiles, searchRoom} from './plan.mjs';
import {relay} from './relay.mjs';
import {Circuit} from '../../../../../src/circuit.js';
import {describeParts} from '../m08/assembly.mjs';
import {bank} from '../compact-room/bank.mjs';
import {stack as compact} from '../compact-room/index.mjs';
import {metres} from '../shared-physics/sorter.mjs';
import {mountBanks} from '../shared-physics/power.mjs';
import {createRoomPhysics} from '../shared-physics/room.mjs';
import {barrelFeed, returnThroat} from '../m18/feed.mjs';
import {installStack} from '../returns/stack.mjs';
import {confluence} from './confluence.mjs';
import * as layouts from './contract.mjs';

function assertFit(a, b) {
  if (a.some((v, i) => Math.abs(v - b[i]) > 1e-9)) throw Error('Socket mismatch ' + a + ' vs ' + b);
}
function sorterBank(
  {d},
  to,
  {drop = 0.12, length = 0.6, lead = 0.18, radius = 0.12, count, descent} = {},
) {
  const [left, right] = d.sorters.map((s) => metres(s.ports.helper));
  const position = left.map((x, i) => (x + right[i]) / 2);
  const join = confluence({span: right[0] - left[0], length, drop, lead}).instantiate('merge1', {
    position,
    yaw: Math.PI / 2,
  });
  const inlet = new Circuit([join]);
  assertFit(left, inlet.port(join.id, 'left').position);
  assertFit(right, inlet.port(join.id, 'right').position);
  const exp = bank('S', inlet.port(join.id, 'out').position, to, {lead: 0, descent, count, radius});
  return {port: 'merge1.out', join, exp};
}
function withJoin(route) {
  if (!route.join) return route;
  const {
    join,
    exp: {circuit},
  } = route;
  const connection = {
    from: {component: join.id, port: 'out'},
    to: {component: circuit.instances[0].id, port: 'in'},
  };
  const full = new Circuit([join, ...circuit.instances], {
    connections: [connection, ...circuit.connections],
  });
  return {...route, exp: describeParts(full)};
}

export function installJoint(world, parts, options = {}) {
  const {cut, delay} = options;
  const {m3, phases} = parts;
  const base = metres(m3.neck);
  const plan = options.optimize ? selectedPlan(parts) : specimen(returnPorts(parts), base, options);
  const {layout, route, placement, profile} = plan;
  const {dx, dy} = placement;
  assertFit(base, placement.base);
  const topology = layouts[layout + 'Topology'];
  const stack = installStack(world, base, {dx, dy, cut, omit: route.P ? [0, 1] : [1], topology});
  const lip = ({socket}) => {
    const owner = socket.id.split('.')[0];
    if (owner === 'merge3') return [base[0] + 0.155, base[1] + 0.1, base[2]];
    const p = stack.find((r) => r.id === owner).entry(1, 0, 0.155);
    p[1] -= 0.01;
    return p;
  };
  const phase = (id) => phases.records.find((r) => r.id === id).d.ports;
  const {P, S, C, H} = route;
  const shared = sorterBank(parts, lip(S), {
    ...profile.s,
    drop: S.head.drop,
    descent: S.head.descent,
    count: S.lifts,
  });
  const routes = P
    ? [relay({phases, to: lip(P), ...profile.p, count: P.lifts, drop: P.head.drop}), shared]
    : [
        {port: 'C.return', exp: bank('C', phase('C').left, lip(C), {count: C.lifts})},
        shared,
        {
          port: 'H.return',
          exp: bank('H', phase('H').right, lip(H), {
            west: true,
            descent: H.head.descent,
            count: H.lifts,
          }),
        },
      ];
  for (const r of routes) {
    const id = r.exp.parts[0].id.split('-')[0];
    const target = topology.routes.find((w) => w.from === r.port)?.to;
    if (target !== route[id].socket.id || r.exp.bodies.filter((b) => b.drive).length !== route[id].lifts)
      throw Error('Inconsistent bank ' + id);
    assertFit(lip(route[id]), r.exp.parts.at(-1).ports.out);
    if (r.join) {
      const actual = new Circuit([r.join]);
      const inputs = returnPorts(parts);
      for (const edge of topology.routes.filter((w) => w.to.startsWith(r.join.id + '.'))) {
        const point = actual.port(r.join.id, edge.to.split('.')[1]).position;
        assertFit(
          point.map((v) => Math.round(v * 1e6)),
          inputs.find((i) => i.from === edge.from).at,
        );
      }
    }
  }
  const mount = mountBanks(world, stack, routes.map(withJoin), {cut, delay});
  const planes = routes
    .filter((r) => r.join)
    .map(({join, exp}) => ({id: join.id, p: exp.entry, dir: Math.sign(-Math.sin(join.yaw))}));
  return {
    ...mount,
    routes,
    topology,
    plan,
    crossings: layouts[layout + 'Crossings'],
    connected: routes.flatMap((r) =>
      r.join
        ? topology.routes.filter((e) => e.to.startsWith(r.join.id + '.')).map((e) => e.from)
        : [r.port],
    ),
    crossing(prev, q) {
      const a = metres(prev),
        b = metres(q);
      for (const {id, p, dir} of planes)
        if (
          (a[2] - p[2]) * dir < 0 &&
          (b[2] - p[2]) * dir >= 0 &&
          Math.abs(b[0] - p[0]) < 0.032 &&
          Math.abs(b[1] - p[1]) < 0.045
        )
          return id + '.out';
      return mount.crossing(prev, q);
    },
  };
}
export function createJointRoom(options = {}) {
  const {bit = 0, cut = null, neck = options.swapped ? 0.066 : 0.072} = options;
  return createRoomPhysics({
    bit,
    cut,
    world: options.world,
    settings: {barrel: {balance: options.balance ?? 2.5, ...options.barrel}},
    feed: barrelFeed({x: options.x ?? -0.004, y: neck, throat: options.throat, leftExtension: 0.04}),
    install(world, parts) {
      const r = installJoint(world, parts, options);
      options.onInstall?.(world, parts, r);
      return r;
    },
  });
}

// To reproduce a historical trial, constrain the same solver to its
// socket layout and candidate geometry. No stage counts in the builder.
function specimen(
  sources,
  base,
  {swapped = false, paired = swapped, p, s, dx = 0.13, dy = swapped ? 0.124 : compact.dy},
) {
  const layout = swapped ? 'swapped' : paired ? 'paired' : 'joint';
  const placement = mounting(base, dx, dy, paired ? 2 : 3);
  const profile = profiles().find((r) =>
    swapped ? r.phaseDrop === 0.075 : r.phaseDrop === undefined && r.sorterDrop === (s?.drop ?? 0.12),
  );
  if (!profile) throw Error('Unknown bank geometry');
  const plan = search(sources, [placement], [{...profile, s, p}]).find((r) => r.layout === layout);
  if (!plan) throw Error('Infeasible mounting ' + layout);
  return plan;
}
// Collector and balance fixed by the physical acceptance grid, not the
// shortest individual run. Derive the bank count and assignment afresh.
export const center = Object.freeze({x: -0.01, neck: 0.066, dy: 0.124, balance: 2.5});
function selectedPlan(parts) {
  const {plans, bound} = searchRoom(parts);
  const best = plans.find(
    ({placement: p}) => p.x === center.x && p.neck === center.neck && p.dy === center.dy,
  );
  if (!best || best.lifts !== bound.reduce((sum, r) => sum + r.lifts, 0))
    throw Error('No minimum plan at the screened location');
  return best;
}
export const separatorProfile = Object.freeze({rim: 0.4, balance: 2.6});
// One physical profile for a loose room and every installed copy. The
// lower collector at (−10, +66) mm narrows across the tray only.
// A null throat replays the earlier collector without a taper.
export function createSharedRoom(bit, {world, cut, delay, barrel, throat = returnThroat} = {}) {
  return createJointRoom({
    ...center,
    bit,
    world,
    cut,
    delay,
    optimize: true,
    barrel: {...separatorProfile, ...barrel},
    throat: throat ?? undefined,
  });
}
