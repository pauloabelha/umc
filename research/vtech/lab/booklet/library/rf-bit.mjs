// One C, one resident B per Shared Bit. All decisions happen in the children.
// The two physical poses are exposed separately to the table observer.
import {Component} from '../../../../../src/component.js';
import {roomNode, requestProtocol} from './room.mjs';
import {device} from './device.mjs';
import {rfInstallation} from './installation.mjs';

const source = 'research/vtech/lab/booklet/library/rf-bit.mjs';
const wires = (pairs) => pairs.map(([from, to]) => ({from, to}));
const limits = 'Ideal wiring. Admit the next request after C has left, all helpers are home and all phase rockers are restored. The interconnections have no qualified physical placement.';

export function rfBit(x = 0, y = 0, id = 'RF') {
  if (![x, y].every(v => v === 0 || v === 1)) throw Error('Invalid RF poses');
  const prefix = id === 'RF' ? '' : id + '/';
  const [X, Y, J] = ['X', 'Y', 'J'].map((s) => prefix + s);
  return Component.compose({
    ...(!prefix && rfInstallation(x, y)),
    id, kind: 'RF-bit', lessonId:'rf-bit', inputs: ['READ', 'FLIP'], outputs: ['R0', 'R1', 'Done'],
    state: 'The digit is 0 for equal poses and 1 for different poses.',
    transition: 'READ preserves the digit and reports its entry value. FLIP changes the digit and takes Done.',
    source, limits,
    probe: {
      ...requestProtocol, digits: [[Y + '/D'], [X + '/D']],
      readout: {parts: [X, Y], parity: true},
    },
    presentation: {valueLabel: 'Digit', poseLabel: 'Initial XY poses'},
    children: [roomNode(X, x), roomNode(Y, y), device('merge', J)],
    wires: wires([
      [id + '.READ', J + '.left'], [J + '.out', X + '.S'],
      [id + '.FLIP', X + '.L'], [X + '.Lexit', id + '.Done'],
      [X + '.0', Y + '.S'], [X + '.1', Y + '.L'],
      [Y + '.Lexit', J + '.right'], [Y + '.0', id + '.R0'], [Y + '.1', id + '.R1'],
    ]),
  });
}

// Poses in order B.X, B.Y, A.X, A.Y. Each digit admits either representative.
export function rfDecjz(poses = '0000') {
  if (typeof poses !== 'string' || !/^[01]{4}$/.test(poses)) throw Error('Expected four poses');
  const [bx, by, ax, ay] = Array.from(poses, Number);
  return Component.compose({
    id: 'Guard', kind: 'DECJZ with RF-bits', lessonId:'rf-decjz', inputs: ['in'], outputs: ['Zero', 'Decremented'],
    state: 'A holds the low digit and B the high digit. Each is the parity of two poses.',
    transition: 'Read up to the first 1. Flip that digit and all lower digits. If neither digit is set, take Zero.',
    source, limits,
    probe: {
      ...requestProtocol, digits: [['A/Y/D'], ['A/X/D'], ['B/Y/D'], ['B/X/D']],
      readout: {parts: ['B', 'A']},
    },
    presentation: {valueLabel: 'BA', poseLabel: 'Initial BX BY AX AY poses'},
    children: [rfBit(ax, ay, 'A'), rfBit(bx, by, 'B'), device('merge', 'M')],
    wires: wires([
      ['Guard.in', 'A.READ'], ['A.R0', 'B.READ'], ['B.R0', 'Guard.Zero'],
      ['B.R1', 'B.FLIP'], ['B.Done', 'M.right'], ['A.R1', 'M.left'],
      ['M.out', 'A.FLIP'], ['A.Done', 'Guard.Decremented'],
    ]),
  });
}
