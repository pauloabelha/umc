import {compose} from '../../../../../src/assembly.js';
import {join} from '../library/index.mjs';
import {lever, requestProtocol} from '../library/room.mjs';
import {device} from '../library/device.mjs';
import {relayEdges, relayParts} from './wiring.mjs';

// Expand the ideal routes into actual module ports, including fan-in.
// Only the first tray is home. An arrival at the second must wait for its peer.
export function makeRelay(pose) {
  const id = 'direct-shared';
  const helper = {material: 'B', id: 'helper@' + id};
  const children = relayParts.map((part) => {
    if (part.role === 'data lever') return lever(part, part.id, pose);
    if (part.role === 'sorter') return device('magnetic', part.id);
    if (part.role !== 'barrel') throw Error('Unknown relay part ' + part.id);
    const home = part.id === 'B1';
    return device('barrel', part.id, home ? [helper] : [], home);
  });
  const inputs = ['S', 'L'];
  const outputs = ['0', '1', 'Lexit'];
  const boundary = new Map([
    ...inputs.map((k) => [k + '.out', id + '.' + k]),
    ...outputs.map((k) => [k + '.in', id + '.' + k]),
  ]);
  const links = relayEdges.map((edge) => edge.map((socket) => boundary.get(socket) ?? socket));
  const wires = join(children, links);
  return compose({
    id,
    lessonId: id,
    kind: 'Shared bit',
    inputs,
    outputs,
    children,
    wires,
    inletLabels: {S: 'S · Branch', L: 'L · Blind'},
    entryLines: {S: 0, L: 1},
    probe: {
      ...requestProtocol,
      digits: [['D']],
      readiness: 'C has exited and the same B is home in Barrel 1. Barrel 2 is empty.',
    },
    state: 'D stores the bit. The positions of B and C distinguish the two meetings.',
    transition:
      'Branch sends C through D to the new bit exit. Blind sends B through D. The second barrel releases C to Lexit (2) and returns B to the first barrel.',
    geometry:
      'One M-08, two M-18 barrels, four M-56 separators and four merges. Logical connections only.',
    limits:
      'The two barrels need measured tipping and rearm limits. The helper return needs a placed lift, tracks, and tested handoffs.',
    source: 'research/vtech/lab/booklet/relay/wiring.mjs',
  });
}
