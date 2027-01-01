import {Component} from '../../../../../src/component.js';
import {compileMechanics} from '../../../../../src/mechanics/contract.js';
import {Circuit} from '../../../../../src/circuit.js';
import {physicalWorld} from '../../../../../src/backends/physical.js';

// Each group publishes aliases for leaf sockets. Only wires between children
// become physical connections. A public inlet or outlet adds no track.
export function physicalPlan(node) {
  const plan = Component.compile(node);
  const parts = [], missing = [], ids = new Set();
  const sockets = plan.leaves.map(({node: leaf, path}) => {
    const view = Component.describe(leaf);
    const instance = leaf.placement;
    const key = path.join('/');
    const ports = new Map();
    if (!instance?.component) {
      missing.push(key + ' (' + view.kind + ') has no placed part');
      return ports;
    }
    if (ids.has(instance.id)) missing.push(key + ' repeats placement ID ' + instance.id);
    ids.add(instance.id);
    parts.push(instance);
    if (!view.capabilities.physical) missing.push(key + ' has no physical implementation');
    const actual = Component.describe(instance);
    for (const side of ['input', 'output']) {
      for (const port of view[side + 's']) {
        if (!actual[side + 's'].includes(port) || leaf.frames?.[port]?.direction !== side)
          missing.push(key + '.' + port + ' has no matching ' + side + ' socket');
        else ports.set(port, Object.freeze({component: instance.id, port}));
      }
    }
    return ports;
  });
  const endpoint = ({component, port}) => sockets[component].get(port);
  const expose = side => Object.freeze(Object.fromEntries(
    Object.entries(side).map(([name, socket]) => [name, endpoint(socket)])));
  const connections = [];
  for (const link of plan.links) {
    const from = endpoint(link.from), to = endpoint(link.to);
    if (from && to) connections.push(Object.freeze({from, to}));
  }
  return Object.freeze({
    inputs: expose(plan.inputs), outputs: expose(plan.outputs),
    parts: Object.freeze(parts), connections: Object.freeze(connections), missing: Object.freeze(missing),
  });
}

function assemble({parts, connections, missing}, options) {
  if (missing.length) throw Error('Incomplete physical placement. ' + missing[0]);
  return new Circuit(parts, {...options, connections});
}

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
    return this.component.session(state);
  }
  timed(model, options) {
    return compileMechanics(this.component, model, options);
  }
  circuit(options) {
    return assemble(this.plan, options);
  }
  async physics(options = {}) {
    // A mixed mechanism installation can own a single live world even
    // when its joints and forces cannot be expressed as a static Circuit.
    if (this.#backend) {
      const installed = await this.#backend.physics(this.component, options);
      try {
        const actual = installed?.component;
        if (typeof actual?.session !== 'function') throw Error('Missing installed Component');
        Component.assertInterface(this.component, actual);
        if (typeof installed.step !== 'function' || typeof installed.snapshot !== 'function')
          throw Error('Missing physical session');
        return installed;
      } catch (error) {
        installed?.dispose?.();
        throw error;
      }
    }
    const {timestep, ...circuit} = options;
    return physicalWorld(this.circuit(circuit), {timestep});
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
