import {elaborateRoom, roomEdges} from '../../../papers/umc-course/engine/room-topology.mjs';
import {compose, unplace} from '../../../../../src/assembly.js';
import {Circuit} from '../../../../../src/circuit.js';
import {withReturns} from '../library/powered.mjs';
import {roomNode} from '../library/room.mjs';
import {confluence} from './confluence.mjs';

// Reassociate fan-in, keeping each original source's wire ID. Strip the
// reference geometry. Each candidate supplies its own placed transport.
export function regroup(changes) {
  const original = elaborateRoom();
  const routes = original.routes.map(({id, from, to}) =>
    Object.freeze({id, from, to: changes[from] ?? to}),
  );
  const sources = new Map(routes.map((e) => [e.from, e]));
  const pieces = original.pieces.map(({id, role, inputs, outputs}) => ({id, role, inputs, outputs}));
  const joins = new Set(pieces.filter((p) => p.role === 'merge').map((p) => p.id));
  if (Object.keys(changes).some((key) => !sources.has(key))) throw Error('Unknown source');
  const sinks = new Set(original.routes.map((e) => e.to));
  for (const {to} of routes) if (!sinks.delete(to)) throw Error('Unknown or repeated input ' + to);
  const chains = new Map();
  for (const {from, to} of roomEdges) {
    const path = [];
    let edge = sources.get(from);
    for (;;) {
      if (!edge || path.includes(edge.id)) throw Error('Broken or cyclic fan-in at ' + from);
      path.push(edge.id);
      if (edge.to === to) break;
      const [owner] = edge.to.split('.');
      if (!joins.has(owner)) throw Error('Changed destination at ' + from);
      edge = sources.get(owner + '.out');
    }
    chains.set(from, Object.freeze(path));
  }
  if (new Set([...chains.values()].flat()).size !== routes.length) throw Error('Unused merge');
  return {pieces, routes, chains, stockFit: false};
}

const single = {
  'S0.helper': 'merge1.left',
  'S1.helper': 'merge1.right',
  'merge1.out': 'merge3.right',
  'H.return': 'merge2.right',
};
export const jointTopology = regroup(single);

// The second paired discharge cannot occur until C has completed its
// first return into B. Only after that discharge can H send B back.
// This causal order permits reusing a return from C and H. It does
// not serialize the first meeting's C and S0/S1 routes.
const pairedWires = {
  ...single,
  'C.return': 'merge0.left',
  'H.return': 'merge0.right',
  'merge0.out': 'merge2.right',
  'L.out': 'merge2.left',
};
export const pairedTopology = regroup(pairedWires);
export const swappedTopology = regroup({
  ...pairedWires,
  'merge0.out': 'merge3.right',
  'merge1.out': 'merge2.right',
});

// Only an observer. Crossings are decoded from the rewired merge chains.
function crossings({chains, routes}, ports) {
  return ports
    .flatMap((port) => chains.get(port).map((id) => routes[id].from))
    .filter((port) => port !== 'L.out' && port !== 'S.out')
    .join(' ');
}
export const jointCrossings = (...ports) => crossings(jointTopology, ports);
export const pairedCrossings = (...ports) => crossings(pairedTopology, ports);
export const swappedCrossings = (...ports) => crossings(swappedTopology, ports);

// One B lives in the room. Only C may be admitted at S or L after setup.
// The sorters send C to the public exits. Therefore only B can arrive at
// the sorter Y, via exactly one of its inputs. Its next destination is identical
// in either case. This argument does not apply to concurrent B/C routes.
export function jointCore(bit, topology = jointTopology, joins = [], scope) {
  if (bit !== 0 && bit !== 1) throw Error('Expected a rocker pose');
  const prefix = scope && scope !== 'direct-shared' ? scope + '/' : '';
  const room = roomNode(scope ?? 'direct-shared', bit, 0, topology);
  const paired = topology !== jointTopology;
  const {id, kind, inputs, outputs, state, transition, lessonId, wires} = room;
  return compose({
    id,
    kind,
    inputs,
    outputs,
    state,
    transition,
    lessonId,
    probe: room.probe,
    inletLabels: room.inletLabels,
    wires,
    source: 'research/vtech/lab/booklet/joint-room/contract.mjs',
    geometry:
      'Three levers, one barrel, three separators, ' +
      (paired ? 'three collectors and two passive Ys.' : 'four collectors and one passive Y.'),
    limits: 'A single resident helper. Wait for it to return before the next request.',
    children: room.children.map((child) => {
      if (child.id !== prefix + 'merge1' && !(paired && child.id === prefix + 'merge0')) return child;
      const join = joins.find((item) => item.id === child.id);
      const fixture = new Circuit([join ?? confluence().instantiate(child.id.slice(prefix.length))]);
      const guide = fixture.contract({
        single: true,
        enrich: () => ({
          source:
            child.id === prefix + 'merge0'
              ? 'research/vtech/lab/booklet/joint-room/relay.mjs'
              : 'research/vtech/lab/booklet/joint-room/confluence.mjs',
          transition: 'Pass one arrival unchanged from either inlet to the shared return.',
        }),
      });
      return join ? guide : unplace(guide, child.id);
    }),
  });
}

export function jointRoom(bit, routes, topology, scope) {
  const prefix = scope && scope !== 'direct-shared' ? scope + '/' : '';
  const paired = routes.some((r) => r.port === prefix + 'merge0.out');
  const ports = (paired ? ['merge0.out', 'merge1.out'] : ['C.return', 'H.return', 'merge1.out']).map(
    (s) => prefix + s,
  );
  const joins = ports
    .filter((p) => p.endsWith('.out'))
    .map((port) => {
      const join = routes.find((r) => r.port === port)?.join;
      if (join?.id !== port.split('.')[0]) throw Error('Missing installed join at ' + port);
      return join;
    });
  topology ??= paired ? pairedTopology : jointTopology;
  if (paired ? ![pairedTopology, swappedTopology].includes(topology) : topology !== jointTopology)
    throw Error('Return banks disagree with room topology');
  const node = jointCore(bit, topology, joins, scope);
  return withReturns(node, routes, ports, 'joint-room/bank');
}
