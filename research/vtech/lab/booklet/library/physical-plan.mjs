import {Circuit} from '../../../../../src/circuit.js';
import {physicalWorld} from '../../../../../src/backends/physical.js';

// Each group publishes aliases for leaf sockets. Only wires between children
// become physical connections. A public inlet or outlet adds no track.
export function physicalPlan(node) {
  const parts = [],
    connections = [],
    missing = [];
  const ids = new Set();
  function visit(n, path) {
    const sockets = new Map([...n.inputs, ...n.outputs].map((port) => [port, undefined]));
    if (!n.children.length) {
      const instance = n.placement;
      if (!instance?.component) {
        missing.push(path + ' (' + n.kind + ') has no placed part');
        return sockets;
      }
      const {id, component} = instance;
      if (ids.has(id)) missing.push(path + ' repeats placement ID ' + id);
      ids.add(id);
      parts.push(instance);
      if (!component.physicalSupported) missing.push(path + ' has no physical implementation');
      for (const [direction, names] of [
        ['input', n.inputs],
        ['output', n.outputs],
      ]) {
        for (const port of names) {
          if (
            component.ports?.[port]?.direction !== direction ||
            n.frames?.[port]?.direction !== direction
          )
            missing.push(path + '.' + port + ' has no matching ' + direction + ' socket');
          else sockets.set(port, Object.freeze({component: id, port}));
        }
      }
      return sockets;
    }

    const children = new Map(n.children.map((child) => [child.id, visit(child, path + '/' + child.id)]));
    function endpoint([child, port]) {
      const ports = children.get(child);
      if (!ports?.has(port)) missing.push(path + '/' + child + '.' + port + ' has no placed endpoint');
      return ports?.get(port);
    }
    for (const wire of n.wires) {
      const a = wire.from.split('.'),
        b = wire.to.split('.');
      if (a[0] === n.id) sockets.set(a[1], endpoint(b));
      else if (b[0] === n.id) sockets.set(b[1], endpoint(a));
      else {
        const from = endpoint(a),
          to = endpoint(b);
        if (from && to) connections.push(Object.freeze({from, to}));
      }
    }
    return sockets;
  }
  const sockets = visit(node, node.id);
  const exposed = (ports) =>
    Object.freeze(Object.fromEntries(ports.map((key) => [key, sockets.get(key)])));
  return Object.freeze({
    inputs: exposed(node.inputs),
    outputs: exposed(node.outputs),
    parts: Object.freeze(parts),
    connections: Object.freeze(connections),
    missing: Object.freeze(missing),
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
        for (const key of ['id', 'inputs', 'outputs'])
          if (!same(this.component[key], actual[key])) throw Error('Installation changed ' + key);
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
