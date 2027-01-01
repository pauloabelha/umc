import {Component} from './component.js';

// Project the already-validated physical graph onto its Composition tree.
// The least common ancestor owns each link. Crossing a group boundary
// introduces a port alias only, never a new mechanism or an extra tick.
const socket = ({component, port}) => component + '.' + port;
const owner = (key) => key.split('.')[0];
const alias = (key) => key.replace('.', '/');
const side = (component, direction) => Component.describe(component)[direction + 's'];

function primitive(circuit, instance, properties) {
  const {id, component} = instance;
  const initial = circuit.initialState(id);
  return Component.leaf({
    id,
    kind: component.name,
    initial,
    inputs: side(component, 'input'),
    outputs: side(component, 'output'),
    inputTypes: component.inputTypes,
    outputTypes: component.outputTypes,
    geometry: component.evidence?.source ?? component.name,
    limits: component.evidence?.scope ?? 'Stock fit is unverified.',
    state: initial === null ? 'None' : 'Initial state ' + JSON.stringify(initial),
    transition:
      initial === null
        ? 'Follow the guide to its outlet.'
        : 'Select the outlet from the retained state and advance the mechanism.',
    frames: Object.fromEntries(Object.keys(component.ports).map((p) => [p, circuit.port(id, p)])),
    gravity: component.elevation,
    placement: instance,
    stockProfile: component.stockProfile,
    probe: component.probe,
    optimization: component.optimization,
    commutes: initial === null,
    ...properties,
    receive({input, token, value}) {
      const next = circuit.pass(id, token, input, value);
      if (next.marble.material !== token.material) throw Error('Material changed at ' + id);
      return {
        output: next.output,
        value: Object.hasOwn(next, 'state') ? next.state : value,
        held: [],
        emitted: [token],
      };
    },
  });
}

export function circuitContract(
  circuit,
  {
    id = 'assembly',
    kind = circuit.composition.name,
    entries,
    exits,
    enrich = () => ({}),
    single = false,
    ...metadata
  } = {},
) {
  const wires = circuit.connections.map(({from, to}) => ({from: socket(from), to: socket(to)}));
  const boundary = (direction, end) => {
    const used = new Set(wires.map((w) => w[end]));
    return Object.fromEntries(
      circuit.instances.flatMap((i) =>
        side(i.component, direction)
          .map((k) => i.id + '.' + k)
          .filter((s) => !used.has(s))
          .map((s) => [alias(s), s]),
      ),
    );
  };
  entries ??= boundary('input', 'to');
  exits ??= boundary('output', 'from');
  const part = (instance) => primitive(circuit, instance, enrich(instance));
  if (single && circuit.instances.length === 1 && !wires.length) return part(circuit.instances[0]);

  function project(group, key, inside, inputs, outputs, info) {
    const children = [],
      links = [],
      groups = [],
      positions = new Map();
    for (const [i, node] of group.children.entries()) {
      const childId =
        node.instance?.id ?? key + '/' + i + '-' + node.name.toLowerCase().replace(/[^a-z0-9]+/g, '-');
      const child = {node, id: childId, inputs: {}, outputs: {}, inside: []};
      groups.push(child);
      for (const instance of node.instance ? [node.instance] : node.instances)
        positions.set(instance.id, child);
    }
    function expose(s, side) {
      const child = positions.get(owner(s));
      if (!child) throw Error('Unknown socket ' + s);
      if (child.node.instance) return s;
      child[side][alias(s)] = s;
      return child.id + '.' + alias(s);
    }
    for (const {from, to} of inside) {
      const a = positions.get(owner(from)),
        b = positions.get(owner(to));
      if (a === b && !a.node.instance) a.inside.push({from, to});
      else links.push({from: expose(from, 'outputs'), to: expose(to, 'inputs')});
    }
    for (const [p, s] of Object.entries(inputs))
      links.push({from: key + '.' + p, to: expose(s, 'inputs')});
    for (const [p, s] of Object.entries(outputs))
      links.push({from: expose(s, 'outputs'), to: key + '.' + p});
    for (const c of groups)
      children.push(
        c.node.instance
          ? part(c.node.instance)
          : project(c.node, c.id, c.inside, c.inputs, c.outputs, enrich(c.node)),
      );
    return Component.compose({
      id: key,
      kind: group.name,
      state: 'Retained by the children.',
      transition: 'Follow each connected outlet.',
      geometry: 'Placed component frames.',
      limits: 'Physical fit remains open.',
      ...info,
      frames: Object.fromEntries(
        Object.entries({...inputs, ...outputs}).map(([name, s]) => [
          name,
          circuit.port(...s.split('.')),
        ]),
      ),
      inputs: Object.keys(inputs),
      outputs: Object.keys(outputs),
      children,
      wires: links,
    });
  }
  return project(circuit.composition, id, wires, entries, exits, {kind, ...metadata});
}
