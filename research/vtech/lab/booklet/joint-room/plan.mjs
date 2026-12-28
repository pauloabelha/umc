// The solver receives only return sockets, passive joins, independently
// justified exclusions and a finite mounting catalogue. The trial fixture
// mixes the older 40 mm core and 60 mm wheels. Keep integer micrometres in
// the search; the compiler checks the original SI frames to 1 nm.
import {planReturns, liftBound} from '../../../../../src/return-planner.js';
import {roomEdges} from '../../../papers/umc-course/engine/room-topology.mjs';
import {metres} from '../shared-physics/sorter.mjs';
import {drops, wheelRise} from '../compact/drops.mjs';
const units = (p) => p.map((v) => Math.round(v * 1e6));
const pitch = 60000;
export const exclusions = [
  {pair: ['S0.helper', 'S1.helper'], reason: 'One resident B, exactly one data outlet per crossing.'},
  {
    pair: ['C.return', 'H.return'],
    reason: 'The barrel must take C back before releasing B toward H.return.',
  },
];

export function returnPorts({phases, d}) {
  const phase = (id) => phases.records.find((r) => r.id === id).d.ports;
  const at = {
    'C.return': phase('C').left,
    'H.return': phase('H').right,
    'S0.helper': metres(d.sorters[0].ports.helper),
    'S1.helper': metres(d.sorters[1].ports.helper),
  };
  return roomEdges
    .filter((e) => Object.hasOwn(at, e.from))
    .map(({from, to}) => ({from, to, at: units(at[from])}));
}

// The two high sockets belong to a serial stack of binary collectors.
// A re-associated pair frees one of these, which becomes a passive Y.
export function mounting(base, dx, dy, size) {
  const sockets = ['merge3', 'merge2', 'merge0'].slice(0, size).map((id, i) => ({
    id: id + '.right',
    to: 'B.in',
    at: units([base[0] + 0.155 - i * dx, base[1] + 0.1 + i * dy, base[2]]),
  }));
  return {id: [size, ...units(base), ...units([dx, dy])].join('/'), sockets, dx, dy, base};
}
function heads(sources, {p = {}, s = {}, phaseDrop = 0.12, sorterDrop = 0.12, descent}) {
  const pos = Object.fromEntries(sources.map((r) => [r.from, r.at]));
  const c = pos['C.return'],
    h = pos['H.return'],
    a = pos['S0.helper'],
    b = pos['S1.helper'];
  const [length, fall] = units([s.length ?? 0.6, s.drop ?? sorterDrop]);
  const [lengthP, fallP] = units([p.length ?? 0.6, p.drop ?? phaseDrop]);
  const track = drops.find((d) => d.id === descent);
  return [
    {id: 'C', from: ['C.return'], at: c},
    {id: 'H', from: ['H.return'], at: [h[0], h[1] - 2 * pitch, h[2]], descent: 'T-15'},
    {
      id: 'P',
      from: ['C.return', 'H.return'],
      at: [(c[0] + h[0]) / 2, h[1] - fallP, c[2] + lengthP],
      drop: fallP / 1e6,
    },
    {
      id: 'S',
      from: ['S0.helper', 'S1.helper'],
      at: [
        (a[0] + b[0]) / 2,
        a[1] - fall - (track?.fall ?? 0) * pitch,
        a[2] - length - (track?.span ?? 0) * pitch,
      ],
      descent: track?.id ?? false,
      drop: fall / 1e6,
    },
  ];
}

// A positive straight after the final turn must accommodate the collar.
// Signed lanes describe disjoint wheel corridors. The full mesh screen
// is independent and can reject a winning frame assignment.
function fit({head, socket, lifts}, placement) {
  const {
    id,
    at: [x, , z],
  } = head;
  const rank = placement.sockets.indexOf(socket);
  if ((id === 'C' && rank !== 2) || (id === 'H' && rank !== 1) || (rank === 2 && id !== 'C'))
    return null;
  if (
    (id === 'P' && placement.sockets.length !== 2) ||
    (id === 'S' && placement.sockets.length === 3 && rank !== 0)
  )
    return null;
  const reach = lifts * 5 * pitch;
  const dx = x - socket.at[0];
  if ((id === 'P' || id === 'S') && (dx + 120000 < pitch || Math.abs(z) + reach < 132500)) return null;
  if (id === 'C' && dx < 380000) return null;
  const lane = {P: 'north', S: 'south', C: 'north', H: 'west'}[id];
  return {cost: reach + Math.abs(z) + Math.abs(dx), reservations: [lane]};
}
export function search(sources, placements, profiles) {
  const results = [];
  for (const profile of profiles) {
    const plans = planReturns({
      returns: sources,
      placements,
      heads: heads(sources, profile),
      exclusive: exclusions,
      rise: wheelRise * pitch,
      trim: 11999,
      fit,
    });
    for (const plan of plans) {
      const route = Object.fromEntries(plan.routes.map((r) => [r.head.id, r]));
      const layout = !route.P ? 'joint' : route.P.socket.id === 'merge3.right' ? 'swapped' : 'paired';
      results.push({...plan, layout, route, profile});
    }
  }
  return results.sort((a, b) => a.lifts - b.lifts || a.cost - b.cost);
}
export function profiles() {
  return [
    {phaseDrop: 0.075, sorterDrop: 0},
    ...['T-15', 'T-08', false].map((descent, i) => ({sorterDrop: i * 0.06, descent})),
  ];
}

// Enumerate the actual lab catalogue. Height and horizontal offsets are
// set together, not tuned independently after choosing a return tree.
export function searchRoom(parts) {
  const origin = metres(parts.b.origin);
  const sites = [];
  for (const x of [-0.004, -0.006, -0.008, -0.01, -0.012])
    for (const neck of [0.065, 0.066, 0.067, 0.072])
      for (const dy of [0.124, 0.128, 0.1320012987012987])
        for (const size of [2, 3]) {
          const base = [origin[0] + x, origin[1] + neck, origin[2]];
          sites.push({...mounting(base, 0.13, dy, size), neck, x});
        }
  const sources = returnPorts(parts);
  const plans = search(sources, sites, profiles());
  // C.return and S0.helper may be occupied concurrently (Lean witness).
  // No common wheel in this model. Relax even the upper collector down
  // to the lowest legal socket and erase all passive drops for a bound.
  const bound = liftBound({returns: sources, placements: sites, rise: wheelRise * pitch}, [
    'C.return',
    'S0.helper',
  ]);
  return {plans, bound};
}
