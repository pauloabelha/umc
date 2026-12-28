// The kit supplies the hypotheses. The optimizer only sees integer offsets,
// certified pass-through kinds and a protected set of observations.
import {optimize, routesOf} from '../../../../../src/optimizer.js';
import {drops, wheelRise, proposedFall} from '../compact/drops.mjs';
import {makeLoop} from '../loop/assembly.mjs';
import {makeCompact} from '../compact/assembly.mjs';

const clear = new Set([
  'StraightTrack',
  'Curve90',
  'Ramp',
  'Beveled seam',
  'M-08 funnel',
  'FerryElevator',
  'Y collector',
  'T-08',
  'M-03',
  'B-01',
  'T-17',
]);
const base = {
  serialized: true,
  transparent: (n) => clear.has(n.kind),
  structure: (n) => ['Support cube', 'Mounting seat'].includes(n.kind),
  opaque: (n) => n.kind === 'Shared bit',
};
const pinWheel = (n) => base.opaque(n) || n.kind === 'FerryElevator';
const lift = {id: 'Lift', rise: wheelRise};
function levels(id) {
  // The two-step loss includes the inlet collector. It is a hypothesis
  // about a mounting, not a measurement of the M-08 alone.
  const heights = {[id + '.drop']: 0, 'elevator.in': 0, 'elevator.out': wheelRise};
  for (const [level, bit] of ['A', 'B'].entries()) {
    heights[bit + '.in'] = -level * proposedFall;
    heights[bit + '.left'] = heights[bit + '.right'] = -(level + 1) * proposedFall;
  }
  return {
    ...base,
    opaque: id === 'simple-loop' ? pinWheel : base.opaque,
    lift,
    drops,
    riseNeeded: ({from, to}) => heights[to] - heights[from],
  };
}
const installed = (exp) =>
  exp.circuit.contract({id: 'direct-loop', entries: {drop: 'funnel.drop'}, exits: {}});
const wheels = (paths) => [...paths.pass.values()].filter((n) => n.kind === 'FerryElevator').length;
function plan(root, policy) {
  const result = optimize(root, policy);
  return {
    ...result,
    before: wheels(result.original) + (root.id === 'simple-loop' ? 1 : 0),
    planned: result.stages === null ? null : result.stages + (root.id === 'simple-loop' ? 1 : 0),
  };
}

export function planChapter(root, id) {
  if (root.kind === 'Shared bit' || id === 'direct-shared')
    return {
      node: root,
      protected:
        'The helper and control can move together. Keep their paths, timing and retained marble intact.',
    };
  if (id === 'barrel')
    return {
      node: root,
      protected: 'The tray releases a pair together. Its receiver must carry both marbles.',
    };
  if (!root.children.length) return {node: root, protected: 'A leaf has no internal wires to shorten.'};
  if (id === 'direct-loop') {
    const bit = routesOf(root, base).kept.get('A').initialState().value;
    return plan(installed(makeLoop({bit})), levels(id));
  }
  return plan(root, ['simple-loop', 'direct-counter'].includes(id) ? levels(id) : base);
}

// A lower bound alone cannot install a board. Admit the independently
// constructed fixture only if BOTH arms share the actual planned sequence,
// all observations agree and the port offsets close in the simulator.
export function checkLoop(result, exp, pitch) {
  const board = installed(exp),
    actual = routesOf(board, base);
  const rocker = actual.kept.get('A');
  if (
    actual.signature !== result.signature ||
    result.stages !== 1 ||
    wheels(actual) !== 1 ||
    rocker.initialState().value !== result.after.kept.get('A').initialState().value
  )
    throw Error('Loop interface, state or lift mismatch');
  const {circuit: c} = exp;
  const y = (id, p) => c.port(id, p).position[1];
  for (const route of actual.routes) {
    const label = (n) =>
      n.kind === 'FerryElevator'
        ? 'Lift'
        : n.kind === 'Ramp'
          ? n.placement.component.evidence.dropLeaf
          : n.inputs.length > 1
            ? 'Join'
            : null;
    const word = route.path.map((id) => label(actual.pass.get(id))).filter(Boolean);
    const expected = result.after.routes
      .find((r) => r.from === route.from)
      .path.map((id) => result.after.pass.get(id).kind);
    if (JSON.stringify(word) !== JSON.stringify(expected)) throw Error('Wrong return at ' + route.from);
  }
  for (const [delta, count] of [
    [y('lift', 'out') - y('lift', 'in'), wheelRise],
    [y('back', 'in') - y('back', 'out'), 1],
    ...['left', 'right'].map((arm) => [y('funnel', 'right') - y('A', arm), proposedFall]),
  ])
    if (Math.abs(delta / pitch - count) > 1e-8) throw Error('Return height mismatch');
  return exp;
}
export function optimizedLoop(options = {}) {
  const {bit = 0, cut, disconnect, pitch = 0.06} = options;
  const original = installed(makeLoop({bit}));
  const result = plan(original, levels(original.id));
  const exp = checkLoop(result, makeCompact({bit, pitch}), pitch);
  return cut || disconnect ? makeCompact({bit, pitch, cut, disconnect}) : exp;
}
