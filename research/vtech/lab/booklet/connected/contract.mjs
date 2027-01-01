import {compose, unplace} from '../../../../../src/assembly.js';
import {Circuit} from '../../../../../src/circuit.js';
import {describe} from '../library/index.mjs';
import {describeTransport} from '../library/transport.mjs';
import {direct, newRun} from '../model.mjs';
import {jointRoom, jointCore, swappedTopology} from '../joint-room/contract.mjs';
import {confluence} from '../joint-room/confluence.mjs';

const source = 'research/vtech/lab/booklet/connected/contract.mjs';

export function boardComponent(word) {
  if (!Number.isInteger(word) || word < 0 || word > 3) throw Error('Expected a two-bit input');
  return describe(
    newRun(
      direct.find((l) => l.id === 'direct-decjz'),
      [word],
    ),
  );
}

// Changing the interior invalidates an installer bound to the original
// geometry. A report or an already expanded board cannot install it again.
export function projectBoard(component, fields) {
  const {install, installation, display, ...definition} = component;
  return compose({...definition, ...fields});
}

// An inventory before physical placement. This follows the same accepted
// room mounting as the live installation and makes no transport claims.
export function boardCore(word) {
  const component = boardComponent(word);
  const children = component.children.map((child) => {
    const {id} = child;
    if (child.probe?.digits) {
      const [bit] = child.probe.digits[0];
      return jointCore(child.initialState().children[bit].value, swappedTopology, [], id);
    }
    const circuit = new Circuit([confluence().instantiate(id)]);
    return unplace(junction({id, exp: {circuit}}));
  });
  return projectBoard(component, {
    children,
    source,
    geometry: 'Two Shared bits and a passive Y. The installed board also includes tracks and lifts.',
    limits: 'This inventory omits transport. Timing and readiness come from the installed board.',
  });
}

// Keep the placement protocol when qualifying a local ID in its parent.
export function scopePlacement(part, id, offset) {
  const position = offset
    ? Object.freeze(part.position.map((v, i) => v + offset[i]))
    : part.position;
  return Object.freeze(Object.assign(Object.create(Object.getPrototypeOf(part)), part, {id, position}));
}

// Local names on repeated stocks become qualified identities in a parent.
// The room's local SI translation applies equally to every connector.
export function scopedRoom({id, offset, bit, routes, topology, board}) {
  const key = (local) => id + '/' + local;
  const place = (part) => scopePlacement(part, key(part.id), offset);
  const pin = (socket) => ({...socket, component: key(socket.component)});
  const scoped = routes.map(({port, join, exp: {circuit}}) => ({
    port: key(port),
    join: join && place(join),
    exp: {
      circuit: new Circuit(circuit.instances.map(place), {
        connections: circuit.connections.map(({from, to}) => ({from: pin(from), to: pin(to)})),
      }),
    },
  }));
  const room = jointRoom(bit, scoped, topology, id);
  // Collapse only aliases. Every other step must correspond to an edge
  // recorded by the room installation, including the powered returns.
  const nodes = collect(room);
  const links = new Map(nodes.flatMap((n) => n.wires.map((w) => [w.from, w.to])));
  const edges = new Map(board.edges.map((e) => [key(e.from), key(e.to)]));
  if (edges.size !== board.edges.length) throw Error('Duplicate room connection in ' + id);
  for (const leaf of nodes.filter((n) => !n.children.length)) {
    for (const port of leaf.outputs) {
      const from = leaf.id + '.' + port;
      let to = links.get(from);
      const seen = new Set();
      while (links.has(to)) {
        if (seen.has(to)) throw Error('Cyclic alias at ' + to);
        seen.add(to);
        to = links.get(to);
      }
      if (to.startsWith(id + '.')) continue;
      if (edges.get(from) !== to) throw Error('Changed room connection at ' + from);
      edges.delete(from);
    }
  }
  if (edges.size) throw Error('Unwired room connection in ' + id);
  return room;
}

const collect = (node) => [node, ...node.children.flatMap(collect)];

// Hardware cut trials may deliberately omit a physical body. Never offer a
// semantic view of a nominal part as if it were present in that experiment.
export function checkInventory({component, rooms, links}) {
  const stock = rooms.flatMap((r) =>
    [...r.board.children, ...r.returnExp.parts].map((p) => r.id + '/' + p.id),
  );
  stock.push(...links.flatMap((l) => l.exp.parts.map((p) => p.id)));
  const ids = new Set(stock);
  if (ids.size !== stock.length) throw Error('Duplicate installed part');
  for (const node of collect(component))
    if (!node.children.length && !ids.delete(node.id)) throw Error('Missing installed part ' + node.id);
  if (ids.size) throw Error('Unwired installed parts ' + [...ids].join(', '));
}

export function guide({id, exp: {circuit}, from, to}, positions) {
  const {instances} = circuit;
  if (!circuit.physicalSupported) throw Error('Unsupported transport ' + id);
  const check = (socket, at) => {
    const point = positions.get(socket);
    if (!point || !at.every((v, i) => Math.abs(point[i] - v) < 1e-8))
      throw Error('Detached transport at ' + socket);
  };
  check(from, circuit.port(instances[0].id, 'in').position);
  check(to, circuit.port(instances.at(-1).id, 'out').position);
  return circuit.contract({
    id,
    kind: 'Connecting track',
    source,
    entries: {in: instances[0].id + '.in'},
    exits: {out: instances.at(-1).id + '.out'},
    state: 'A marble may be in transit at any internal socket.',
    transition: 'Carry the same marble to the next inlet.',
    geometry: 'Placed rails and powered lifts from the installed circuit.',
    limits: 'Candidate geometry. Apertures and supports require measurements.',
    enrich: (part) => describeTransport(part, source),
  });
}

export function junction({id, exp: {circuit}}) {
  if (
    circuit.instances.length !== 1 ||
    circuit.instances[0].id !== id ||
    circuit.instances[0].component.name !== 'Passive Y' ||
    !circuit.physicalSupported
  )
    throw Error('The outlet merge requires a placed junction');
  return circuit.contract({
    single: true,
    enrich: () => ({
      source,
      transition: 'Pass the same marble from either inlet to the common outlet.',
    }),
  });
}

export function bindBoard(component, {rooms, links, join}) {
  const order = component.children.filter((c) => c.probe?.digits);
  if (rooms.some((room, i) => order[i]?.id !== room.id)) throw Error('Changed room order');
  const children = rooms.map(scopedRoom);
  const merge = junction(join);
  children.push(merge);
  const positions = new Map(
    rooms.flatMap((room) => Object.entries(room.ports).map(([k, p]) => [room.id + '.' + k, p])),
  );
  for (const port of [...merge.inputs,...merge.outputs])
    positions.set(merge.id + '.' + port, join.exp.circuit.port(merge.id, port).position);
  for (const original of component.children) {
    const actual = children.find((c) => c.id === original.id);
    if (
      !actual ||
      ['inputs', 'outputs'].some((k) => JSON.stringify(original[k]) !== JSON.stringify(actual[k]))
    )
      throw Error('Changed child interface ' + original.id);
    if (original.probe?.digits) {
      const [bit] = original.probe.digits[0];
      if (actual.initialState().children[bit].value !== original.initialState().children[bit].value)
        throw Error('Changed initial state ' + original.id);
    }
  }
  if (children.length !== component.children.length) throw Error('Unexpected component in installation');
  const transport = links.filter((p) => p.id !== join.id || p.from);
  const used = new Set(),
    wires = [];
  for (const wire of component.wires) {
    // The lesson alone declares endpoints. Boundary aliases cost no step.
    const root = component.id + '.';
    if (wire.from.startsWith(root) || wire.to.startsWith(root)) {
      wires.push(wire);
      continue;
    }
    const path = transport.find((link) => link.from === wire.from);
    if (!path || path.to !== wire.to) throw Error('Missing or misdirected link at ' + wire.from);
    used.add(path);
    const rail = guide(path, positions);
    children.push(rail);
    wires.push({...wire, to: rail.id + '.in'}, {from: rail.id + '.out', to: wire.to});
  }
  if (used.size !== transport.length) throw Error('Unused or repeated link');
  return projectBoard(component, {
    children,
    wires,
    source,
    geometry: rooms.length + ' Shared bits, ' + used.size + ' connecting tracks and an outlet junction.',
    limits:
      'Candidate apparatus. Read the observed exit and both resident returns before another operation.',
  });
}
