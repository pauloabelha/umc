// The kit supplies the hypotheses. The optimizer only sees integer offsets,
// certified pass-through kinds and a protected set of observations.
import {optimize, routesOf} from '../../../../../src/optimizer.js';
import {drops, wheelRise, proposedFall} from '../compact/drops.mjs';
import {makeLoop} from '../loop/assembly.mjs';
import {makeCompact} from '../compact/assembly.mjs';

const base = {
  serialized: true,
  transparent: n => !!n.optimization?.transparent,
  structure: n => !!n.optimization?.structure,
  opaque: n => !!n.optimization?.opaque,
};
const pinWheel = n => base.opaque(n) || n.optimization?.lift;
const lift = {id: 'Lift', rise: wheelRise};
function levels(id, pinned = false) {
  // The two-step loss includes the inlet collector. It is a hypothesis
  // about a mounting, not a measurement of the M-08 alone.
  const heights = {[id + '.drop']: 0, 'elevator.in': 0, 'elevator.out': wheelRise};
  for (const [level, bit] of ['A', 'B'].entries()) {
    heights[bit + '.in'] = -level * proposedFall;
    heights[bit + '.left'] = heights[bit + '.right'] = -(level + 1) * proposedFall;
  }
  return {
    ...base,
    opaque: pinned ? pinWheel : base.opaque,
    lift,
    drops,
    riseNeeded: ({from, to}) => heights[to] - heights[from],
  };
}
const installed = (exp) =>
  exp.circuit.contract({id: 'direct-loop', entries: {drop: 'funnel.drop'}, exits: {}});
const wheels = (paths) => [...paths.pass.values()].filter(n => n.optimization?.lift).length;
function plan(root, policy, fixed = 0) {
  const result = optimize(root, policy);
  return {
    ...result,
    before: wheels(result.original) + fixed,
    planned: result.stages === null ? null : result.stages + fixed,
  };
}

// Component-owned rewrite policies keep their own geometry and witnesses.
export const simplePolicy = Object.freeze({
  note: 'The lift inlet marks a completed lap. A three-level lift needs three levels of descent. The installed model uses a separate 60 mm rise and ramp.',
  plan: root => plan(root, levels(root.id, true), 1),
});
export const counterPolicy = Object.freeze({
  note: 'One lift after B can feed the lift shared with A. This assumes two levels per stage and level joins. The simulator still runs the thirteen-wheel reference.',
  plan: root => plan(root, levels(root.id)),
});
export const loopPolicy = Object.freeze({
  note: 'Both arms feed the same wheel. It raises the marble three levels. A T-08 drops one on the way back. This is the candidate running above.',
  plan(root) {
    const bit = routesOf(root, base).kept.get('A').initialState().value;
    const original = installed(makeLoop({bit}));
    return plan(original, levels(original.id));
  },
});

export function planChapter(root) {
  const policy = root.optimization;
  if (policy?.protected) return {node: root, protected: policy.protected};
  if (!root.children.length) return {node: root, protected: 'A leaf has no internal wires to shorten.'};
  return policy?.plan ? policy.plan(root) : plan(root, base);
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
      n.optimization?.lift
        ? 'Lift'
        : n.placement?.component.evidence?.dropLeaf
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
