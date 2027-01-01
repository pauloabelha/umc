import {physicalPlan, assemble, openPhysical} from '../../../../../src/installation.js';
export {physicalPlan};

// Compatibility for callers that also inspect or audit a placed circuit.
export class VTechBuilder {
  #plan;
  #backend;
  constructor(component, backend) {
    if (backend && typeof backend.physics !== 'function') throw Error('Missing installation backend');
    this.#backend = backend;
    this.component = component;
    Object.freeze(this);
  }
  get plan() {
    return (this.#plan ??= physicalPlan(this.component));
  }
  semantic(state) {
    return this.component.semantic(state);
  }
  timed(model, options) {
    return this.component.timed(model, options);
  }
  circuit(options) {
    return assemble(this.plan, options);
  }
  physics(options) {
    if (this.#backend) return openPhysical(this.component, options, this.#backend.physics.bind(this.#backend));
    return this.component.physics(options);
  }
  check(exp) {
    return checkPlan(this.plan, exp);
  }
}

const socket = (p) => p.component + '.' + p.port;
const edges = (links) => links.map(({from, to}) => socket(from) + ' → ' + socket(to)).sort();
const same = (a, b) => JSON.stringify(a) === JSON.stringify(b);

// Fresh simulator sessions may instantiate the same contract in a different
// order. Compare the keyed placements and port pairs, never array offsets.
export function checkPlacement(node, exp) {
  return checkPlan(physicalPlan(node), exp);
}

function checkPlan(plan, exp) {
  const circuit = assemble(plan, {scale: exp.circuit?.scale});
  const parts = new Map(exp.parts.map((p) => [p.id, p]));
  if (parts.size !== exp.parts.length || parts.size !== plan.parts.length)
    throw Error('Physical part count mismatch');
  const installed = new Map(exp.circuit?.instances.map((i) => [i.id, i]));
  if (exp.circuit && installed.size !== parts.size) throw Error('Physical instance count mismatch');
  for (const {id, component, position, yaw} of plan.parts) {
    const part = parts.get(id);
    if (
      part?.kind !== component.name ||
      Object.keys(part.ports).length !== Object.keys(component.ports).length
    )
      throw Error('Physical part mismatch at ' + id);
    for (const port of Object.keys(component.ports)) {
      if (!same(part.ports[port], circuit.port(id, port).position))
        throw Error('Physical socket mismatch at ' + id + '.' + port);
    }
    const other = installed.get(id);
    if (
      exp.circuit &&
      (!other ||
        !same(other.position, position) ||
        other.yaw !== yaw ||
        other.component.name !== component.name ||
        !same(other.component.initialState, component.initialState))
    )
      throw Error('Physical instance mismatch at ' + id);
  }
  const expected = edges(plan.connections);
  if (
    !same(edges(exp.connections), expected) ||
    (exp.circuit && !same(edges(exp.circuit.connections), expected))
  )
    throw Error('Physical connection mismatch');
  return plan;
}
