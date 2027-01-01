import {Component} from '../../../../../src/component.js';
import {elaborateRoom} from '../../../papers/umc-course/engine/room-topology.mjs';
import {bitModule} from '../m08/assembly.mjs';
import {device} from './device.mjs';
import {sharedInstallation} from './installation.mjs';

const topology = elaborateRoom();
const entryLines = Object.freeze({S: 0, L: 1});
const source = 'research/vtech/papers/umc-course/engine/room-topology.mjs';
const rocker = bitModule(0);

// A phase lever names the two physical outlets for what they feed. Its
// retained value here is the pose, the complement of the Lean next arm.
export function lever(part, id, pose) {
  const [left, right] = part.outputs;
  return Component.leaf({
    id,
    kind: 'M-08 Bit',
    stockProfile: rocker.stockProfile,
    label: part.role,
    gravity: 'fall',
    inputs: part.inputs,
    outputs: part.outputs,
    probe: {binary: true, materialIndependent: true},
    initial: pose,
    state: 'One retained pose, 0 or 1.',
    transition: '0 → 1 via ' + right + '. 1 → 0 via ' + left + '.',
    geometry: 'The Bit rocker contract with named Shared Bit outlets.',
    limits:
      'In this component the lever is schematic. M-08 placement and its surrounding tracks are unqualified.',
    source: 'research/vtech/lab/booklet/m08/assembly.mjs',
    lessonId: 'direct-bit',
    receive({token, value}) {
      const result = rocker.semantic({state: value, marble: token});
      return {
        output: result.output === 'left' ? left : right,
        value: result.state,
        emitted: [token],
        held: [],
      };
    },
  });
}

export const requestProtocol = Object.freeze({
  request: 'C',
  setup: Object.freeze({material: 'B', port: 'helper'}),
  protocol:
    'Only one C at a time may request an operation. Each Shared Bit keeps a B helper. External B and simultaneous arrivals are probes outside this protocol.',
});
export function roomNode(id, pose, stage = 0, template = topology, label = null) {
  const prefix = id === 'direct-shared' ? '' : id + '/';
  const helper = {id: 'helper@' + id, material: 'B'};
  // At a first exit a helper can still owe X and H, or just H. Such a
  // snapshot is *not* permission to install another B in the barrel.
  const pending = stage ? {[prefix + (stage === 1 ? 'H' : 'X') + '.in']: [helper]} : {};
  return Component.compose({
    id,
    kind: 'Shared bit',
    ...(!stage && template === topology && sharedInstallation(pose)),
    optimization: {
      opaque: true,
      protected: 'The helper and control can move together. Keep their paths, timing and retained marble intact.',
    },
    presentation: {shortName: 'Shared Bit'},
    label,
    inputs: Object.keys(entryLines),
    entryLines,
    probe: {
      ...requestProtocol,
      digits: [[prefix + 'D']],
      readiness: 'B is back in the barrel and both phase levers have returned to 1.',
    },
    inletLabels: {S: 'S · Branch', L: 'L · Blind'},
    outputs: ['0', '1', 'Lexit'],
    lessonId: 'direct-shared',
    source,
    state: 'D stores the bit. C and H store the meeting phase. One B remains inside the component.',
    transition:
      'S sends C to D and reports the new pose. L sends B to D between two meetings and C to Lexit. At merge4 the material preserves the distinction.',
    geometry: 'Three levers, one barrel, three separators and five merges.',
    limits:
      'A control exit may precede the return of B. The 20 internal connections still require physical qualification.',
    pending,
    build() {
      const children = [],
        boundary = new Map();
      for (const part of template.pieces) {
        const key = prefix + part.id;
        switch (part.role) {
          case 'boundary inlet':
            boundary.set(part.id + '.out', id + '.' + part.id);
            break;
          case 'boundary exit':
            boundary.set(part.id + '.in', id + '.' + part.id);
            break;
          case 'data lever':
            children.push(lever(part, key, pose));
            break;
          case 'phase lever':
            children.push(lever(part, key, part.id === 'H' && stage ? 0 : 1));
            break;
          case 'barrel':
            children.push(device('barrel', key, stage ? [] : [helper], true));
            break;
          case 'sorter':
            children.push(device('magnetic', key));
            break;
          case 'merge':
            children.push(device('merge', key));
            break;
          default:
            throw Error('Unknown room part ' + key);
        }
      }
      const socket = (s) => boundary.get(s) ?? prefix + s;
      const wires = template.routes.map((r) => ({
        id: id + '#' + r.id,
        from: socket(r.from),
        to: socket(r.to),
      }));
      return {children, wires};
    },
  });
}
