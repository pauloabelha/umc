import {instrumentPaths} from './fixture-session.js';
import {Circuit} from './circuit.js';
import {describe, assertInterface} from './reflection.js';
import {compile} from './topology.js';

// Each group publishes aliases for leaf sockets. Only wires between children
// become physical connections. A public inlet or outlet adds no track.
export function physicalPlan(node) {
  const plan = compile(node);
  const parts = [], missing = [], ids = new Set();
  const sockets = plan.leaves.map(({node: leaf, path}) => {
    const view = describe(leaf);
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
    const actual = describe(instance);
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

export function assemble({parts, connections, missing}, options) {
  if (missing.length) throw Error('Incomplete physical placement. ' + missing[0]);
  return new Circuit(parts, {...options, connections});
}

export async function openPhysical(node, options = {}, install = node.install) {
  if (node.physicalSupported === false || (!install && !describe(node).capabilities.physical))
    throw Error('Incomplete physical placement. ' + node.id + ' has no physical implementation');
  if (install) {
    const rig = await install(node, options);
    try {
      if (!rig?.component || (typeof rig.component.session !== 'function' &&
          typeof rig.component.semantic !== 'function')) throw Error('Missing installed Component');
      assertInterface(node, rig.component);
      if (typeof rig.step !== 'function' || typeof rig.snapshot !== 'function' || typeof rig.dispose !== 'function')
        throw Error('Missing physical session');
      return rig;
    } catch (error) {
      if (typeof rig?.dispose === 'function') await rig.dispose();
      throw error;
    }
  }
  const {timestep, ...settings} = options;
  const plan = physicalPlan(node);
  const circuit = assemble(plan, settings);
  const {physicalWorld} = await import('./backends/physical.js');
  const steps = circuit.instances.reduce((n, p) => Math.max(n, p.component.subdivisions), 4);
  const interval = Math.min(1 / 30, Math.sqrt(circuit.scale) / (60 * steps));
  const world = await physicalWorld(circuit, {timestep: timestep === undefined ? interval : timestep});
  try {
    return instrumentPaths(world, node, circuit, plan);
  } catch (error) {
    world.dispose();
    throw error;
  }
}
