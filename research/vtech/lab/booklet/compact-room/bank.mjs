import {trimInlet, trimCatch, collar} from './trim.mjs';
import {Circuit} from '../../../../../src/circuit.js';
import {curveTrack} from '../../../../../src/components/curve-track.js';
import {straightTrack} from '../../../../../src/components/straight-track.js';
import {add, yawVector} from '../../../../../src/geometry/transforms.js';
import {describeParts} from '../m08/assembly.mjs';
import {cubeWheel} from '../compact/wheel.mjs';
import {dropTrack} from '../compact/drops.mjs';

const pitch = 0.06,
  seam = pitch,
  dog = 0.09,
  shift = 0.0125;
const wheel = trimInlet(cubeWheel({pitch, trim: true}));

// Follow the path from the real discharge. The two wider S banks
// need a 180 mm lateral separation in addition to their initial offset.
export function bank(
  id,
  from,
  to,
  {count = {C: 4, H: 4, S0: 6, S1: 5}[id], descent, lead, west = false, radius} = {},
) {
  if (!(Number.isSafeInteger(count) && count > 0)) throw Error('Missing bank size');
  const bend = radius ?? (id === 'C' ? 0.1 : 0.12);
  const instances = [],
    connections = [];
  const isS = id.startsWith('S'),
    first = id === 'S0';
  let position = from,
    yaw = isS ? Math.PI / 2 : -Math.PI / 2;
  function addPart(key, c) {
    const prev = instances.at(-1),
      node = c.instantiate(id + '-' + key, {position, yaw});
    instances.push(node);
    if (prev)
      connections.push({from: {component: prev.id, port: 'out'}, to: {component: node.id, port: 'in'}});
    position = add(position, yawVector(c.ports.out.position, yaw));
  }
  function turn(i, sign, r = bend) {
    addPart('turn' + i, curveTrack({radius: r, turn: 90 * sign}));
    yaw -= (sign * Math.PI) / 2;
  }
  function straight(key, length) {
    if (length > 1e-9) {
      const track = straightTrack({length, width: key === 'lead' ? 0.052 : 0.06});
      addPart(key, key === 'lead' && isS ? trimCatch(track) : track);
    } else if (length < -1e-9) throw Error('Short ' + id + '.' + key + ' ' + length);
  }
  straight('lead', lead ?? (id === 'S1' ? 0.36 : 0.42));
  if (id === 'H') turn(0, 1, 0.09);
  if (first) {
    turn('a', -1, dog);
    turn('b', 1, dog);
  }
  const drop = descent ?? (isS ? (first ? 'T-08' : 'T-15') : null);
  if (drop) addPart('drop0', dropTrack(drop, pitch));
  for (let i = 1; i <= count; i++) addPart('lift' + i, wheel);
  if (isS || id === 'P') {
    // The paired phase bank approaches from the other end of the board.
    const sign = isS ? 1 : -1;
    turn(1, sign);
    if (first) straight('lane', 2 * dog);
    turn(2, sign);
    straight('back', sign * (to[2] - position[2]) - (first ? 2 : 1) * bend - (first ? seam : shift));
    turn(3, sign);
    straight('cross', position[0] - to[0] - (first ? bend + shift : seam));
    if (first) turn(4, -1);
  } else if (id === 'C') {
    const finalBend = 0.12;
    turn(1, 1);
    straight('cross', position[0] - to[0] - bend - finalBend - seam);
    turn(2, 1);
    straight('back', position[2] - to[2] - finalBend - shift);
    turn(3, -1, finalBend);
  } else {
    turn(1, -1);
    turn(2, -1);
    straight('back', west ? to[0] - position[0] + seam : to[0] - position[0] - bend - shift);
    turn(3, -1);
    straight('tail', position[2] - to[2] - (west ? bend + shift : seam));
    if (west) turn(4, -1);
  }
  addPart(
    'collar',
    collar({
      length: seam,
      drop: Math.max(0, position[1] - to[1]),
      offset: isS && !first ? -shift : shift,
    }),
  );
  const delta = position.map((v, i) => v - to[i]);
  if (Math.hypot(...delta) > 1e-9) throw Error('Misaligned ' + id + ' ' + delta);
  return {...describeParts(new Circuit(instances, {connections})), entry: from, delta};
}
export function compactBanks({d, phases, metres, c, s0, s1, h}) {
  const phase = (id) => phases.records.find((r) => r.id === id).d.ports;
  return [
    {port: 'C.return', exp: bank('C', phase('C').left, c)},
    {port: 'S0.helper', exp: bank('S0', metres(d.sorters[0].ports.helper), s0)},
    {port: 'S1.helper', exp: bank('S1', metres(d.sorters[1].ports.helper), s1)},
    {port: 'H.return', exp: bank('H', phase('H').right, h)},
  ];
}
