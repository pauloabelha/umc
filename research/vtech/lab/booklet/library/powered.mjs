import {describeTransport} from './transport.mjs';
import {Component} from '../../../../../src/component.js';
import {roomEdges} from '../../../papers/umc-course/engine/room-topology.mjs';
import {roomNode} from './room.mjs';

// Refine just the four returns. A routed edge still has the old identity at
// its entrance. The intermediate sockets and placements come from the exact
// Circuit that the rig used to create its colliders and drives.
const returns = roomEdges.filter((w) => w.to === 'B.in' && w.from !== 'L.out').map((w) => w.from);
export function poweredRoom(bit, routes) {
  if (bit !== 0 && bit !== 1) throw Error('Expected a rocker pose');
  return withReturns(roomNode('direct-shared', bit), routes, returns);
}

export function withReturns(room, routes, ports, routeFile) {
  const children = room.children.slice(),
    wires = room.wires.slice(),
    missing = new Set(ports);
  const leaves = new Set();
  for (const {port, exp} of routes) {
    if (!missing.delete(port)) throw Error('Unknown or repeated return ' + port);
    const index = wires.findIndex((w) => w.from === port);
    if (index < 0) throw Error('Missing room connection ' + port);
    const edge = wires[index],
      id = port.replace('.', '-');
    const {instances} = exp.circuit;
    for (const part of instances) {
      if (leaves.has(part.id)) throw Error('Repeated transport identity ' + part.id);
      leaves.add(part.id);
    }
    const short = instances.some(
      (p) => p.component.name === 'FerryElevator' && p.component.evidence.dimensions.riseLevels === 3,
    );
    const file = short
      ? 'compact-room/bank'
      : port === 'H.return'
        ? 'returns/helper-route'
        : port === 'C.return'
          ? 'returns/lift'
          : 'shared-physics/helper';
    const source = 'research/vtech/lab/booklet/' + (routeFile ?? file) + '.mjs';
    children.push(
      exp.circuit.contract({
        id,
        kind: 'Powered return',
        source,
        entries: {in: instances[0].id + '.in'},
        exits: {out: instances.at(-1).id + '.out'},
        state: 'One pending collection per occupied inlet.',
        transition: 'Pass the same marble through the connected rails and driven wheels.',
        geometry: 'Placed rails, seams and wheel pockets from the room simulation.',
        limits: 'Contact timing, drive phase and stock fit require independent validation.',
        enrich: (part) => describeTransport(part, source),
      }),
    );
    wires[index] = {...edge, to: id + '.in'};
    wires.push({from: id + '.out', to: edge.to});
  }
  if (missing.size) throw Error('Missing returns ' + [...missing].join(', '));
  const {id, kind, inputs, outputs, lessonId, source, state, transition, geometry} = room;
  return Component.compose({
    id,
    kind,
    inputs,
    outputs,
    lessonId,
    probe: room.probe,
    inletLabels: room.inletLabels,
    source,
    state,
    transition,
    children,
    wires,
    geometry: geometry + ' ' + ports.length + ' returns add ' + leaves.size + ' transport parts.',
    limits:
      'The routing is executable. Check physical receipts separately for contact failures, waiting time and rearming.',
  });
}
