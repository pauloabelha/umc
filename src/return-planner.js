// Exact cover of a finite placement catalogue. Coordinates are integer
// length units, [x, height, z]. Only the caller knows how to turn a route
// into parts. A solution is a wiring proposal, never a timing certificate.
const key = (a, b) => JSON.stringify([a, b].sort());
function point(p) {
  if (!Array.isArray(p) || p.length !== 3 || !p.every(Number.isSafeInteger))
    throw Error('Unknown or nonintegral port position');
}
function unique(items, name) {
  const names = new Set();
  for (const item of items) {
    if (typeof item !== 'string' || !item || names.has(item)) throw Error('Bad ' + name);
    names.add(item);
  }
  return names;
}

// Each placement exposes distinct input sockets of a passive collector
// tree. Each head offers a passive path from one or more return outlets
// to a common launch. Its shared suffix must be safe for every pair.
// Unknown interference is conservative. Each fit supplies a geometric
// witness and optional exclusive reservations for the backend to check.
export function planReturns({returns, placements, heads, exclusive = [], rise, trim = 0, fit}) {
  if (
    !returns.length ||
    !Number.isSafeInteger(rise) ||
    rise <= 0 ||
    !Number.isSafeInteger(trim) ||
    trim < 0 ||
    trim >= rise ||
    typeof fit !== 'function'
  )
    throw Error('Invalid return planning domain');
  const ids = unique(
    returns.map((r) => r.from),
    'return',
  );
  unique(
    heads.map((h) => h.id),
    'head',
  );
  unique(
    placements.map((p) => p.id),
    'placement',
  );
  const sources = new Map(returns.map((r) => [r.from, r]));
  for (const r of returns) {
    point(r.at);
    if (!r.to) throw Error('Missing continuation');
  }
  const proofs = new Map();
  for (const {pair, reason} of exclusive) {
    if (!Array.isArray(pair) || pair.length !== 2) throw Error('Expected a pair of returns');
    const [a, b] = pair;
    if (!ids.has(a) || !ids.has(b) || a === b || !reason) throw Error('Missing exclusion witness');
    proofs.set(key(a, b), reason);
  }
  const usable = heads.filter((h) => {
    point(h.at);
    if (!h.from.length) throw Error('Empty launch');
    unique(h.from, 'source');
    const target = sources.get(h.from[0])?.to;
    for (const [i, id] of h.from.entries()) {
      const source = sources.get(id);
      if (!source) throw Error('Unknown return ' + id);
      if (source.to !== target || h.at[1] > source.at[1]) return false;
      if (h.from.slice(0, i).some((a) => !proofs.has(key(a, id)))) return false;
    }
    return true;
  });
  const plans = [];
  for (const placement of placements) {
    const {sockets} = placement;
    unique(
      sockets.map((s) => s.id),
      'socket',
    );
    for (const s of sockets) point(s.at);
    const choices = sockets.map((socket) =>
      usable.flatMap((head) => {
        if (sources.get(head.from[0]).to !== socket.to) return [];
        const debt = socket.at[1] - head.at[1];
        const lifts = Math.max(0, Math.ceil(debt / rise));
        const residual = lifts * rise - debt;
        if (residual > trim) return [];
        const route = {head, socket, lifts, residual};
        const witness = fit(route, placement);
        if (!witness) return [];
        const {reservations = [], cost} = witness;
        unique(reservations, 'reservation');
        if (!Number.isFinite(cost) || cost < 0) throw Error('Invalid routing cost');
        return [{...route, witness, reservations}];
      }),
    );
    function assign(routes, left, taken, lifts, cost) {
      if (routes.length === sockets.length) {
        if (!left.size) plans.push({placement, routes, lifts, cost});
        return;
      }
      for (const route of choices[routes.length]) {
        if (!route.head.from.every((s) => left.has(s)) || route.reservations.some((c) => taken.has(c)))
          continue;
        const rest = new Set(left);
        for (const id of route.head.from) rest.delete(id);
        assign(
          [...routes, route],
          rest,
          new Set([...taken, ...route.reservations]),
          lifts + route.lifts,
          cost + route.witness.cost,
        );
      }
    }
    assign([], ids, new Set(), 0, 0);
  }
  return plans.sort((a, b) => a.lifts - b.lifts || a.cost - b.cost);
}

// A simultaneous set is a witness against sharing any single-occupant
// bank. Relax placement by letting each use its own lowest compatible
// socket, with zero passive loss. The sum bounds all feasible wirings.
export function liftBound({returns, placements, rise}, simultaneous) {
  if (!Number.isSafeInteger(rise) || rise <= 0) throw Error('Invalid rise');
  unique(simultaneous, 'simultaneous return');
  return simultaneous.map((from) => {
    const source = returns.find((r) => r.from === from);
    if (!source) throw Error('Unknown return ' + from);
    const sinks = placements.flatMap((p) => p.sockets).filter((s) => s.to === source.to);
    if (!sinks.length) throw Error('No compatible socket for ' + from);
    point(source.at);
    let floor = Infinity;
    for (const sink of sinks) {
      point(sink.at);
      floor = Math.min(floor, sink.at[1]);
    }
    const debt = floor - source.at[1];
    return {from, debt, lifts: Math.max(0, Math.ceil(debt / rise))};
  });
}
