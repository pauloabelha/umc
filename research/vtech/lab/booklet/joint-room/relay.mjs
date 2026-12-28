// Both phase rails head along +z. The first C must finish this return
// before the barrel can send B through it on H's second visit.
import {Circuit} from '../../../../../src/circuit.js';
import {bank} from '../compact-room/bank.mjs';
import {confluence} from './confluence.mjs';

export function relay({phases, to, count = 4, length = 0.6, drop = 0.12}) {
  const port = (id) => phases.records.find((r) => r.id === id).d.ports;
  const c = port('C').left,
    h = port('H').right;
  const guide = confluence({
    span: c[0] - h[0],
    leftHeight: c[1] - h[1],
    rightBack: c[2] - h[2],
    length,
    drop,
    trim: false,
  });
  const join = guide.instantiate('merge0', {
    position: [(c[0] + h[0]) / 2, h[1], c[2]],
    yaw: -Math.PI / 2,
  });
  const from = new Circuit([join]).port(join.id, 'out').position;
  const exp = bank('P', from, to, {count, lead: 0});
  return {port: 'merge0.out', join, exp};
}
