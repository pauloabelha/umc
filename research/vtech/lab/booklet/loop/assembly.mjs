import {Component} from '../../../../../src/component.js';
import {Composition} from '../../../../../src/composition.js';
import {Circuit} from '../../../../../src/circuit.js';
import {straightTrack} from '../../../../../src/components/straight-track.js';
import {curveTrack} from '../../../../../src/components/curve-track.js';
import {ramp} from '../../../../../src/components/ramp.js';
import {ferry} from '../../../../../src/components/ferry.js';
import {add, yawVector} from '../../../../../src/geometry/transforms.js';
import {first, second, plate} from '../../../../shared-toggle/counter-second-ferry-wide/tandem.mjs';
import {captureBowl, describeParts, funnel, bitModule, metres, u} from '../m08/assembly.mjs';
import {candidate, placement} from '../m08/ripple.mjs';
export {u, metres};
const port = (direction, position, normal) => ({direction, position, normal, up: [0, 1, 0]});
const transfer = ({marble}) => ({marble, output: 'out'});

// Translate the existing tandem seam from its published -X orientation to local +X.
const local = (p) =>
  yawVector(
    p.map((v, i) => v - first[i]),
    -Math.PI
  );
const seamOrigin = [0.18, 0.06, 0];
const relative = (p) => local(p).map((x, i) => x - seamOrigin[i]);
export function bevel() {
  const vertices = plate.shape.vertices.flatMap((_, i, v) => (i % 3 ? [] : relative(v.slice(i, i + 3))));
  return new Component({
    name: 'Beveled seam',
    stockProfile: 'Beveled seam',
    presentation: {
      transport: {
        source: 'research/vtech/lab/booklet/loop/assembly.mjs',
        transition: 'Carry the marble onto the next lift.',
      },
    },
    optimization: {transparent: true},
    elevation: 'fall',
    expectedDuration: 1,
    ports: {in: port('input', [0, 0, 0], [-1, 0, 0]), out: port('output', relative(second), [1, 0, 0])},
    evidence: {
      source: 'counter-second-ferry-wide/tandem.mjs',
      scope: 'Provisional seam, no stock connector identified',
    },
    semantic: transfer,
    physical(id) {
      return {bodies: [{...plate, id: id + '/plate', color: '#b49549', shape: {...plate.shape, vertices}}]};
    },
  });
}
export function makeLoop({
  bit = 0,
  cut = false,
  disconnect = null,
  counter = false,
  bend = 1.5,
  top = 4.65,
  lead = 1.7,
} = {}) {
  if (!Number.isInteger(bit) || bit < 0 || bit > (counter ? 3 : 1)) throw Error('Invalid bit');
  const bowl = {...candidate, top};
  const connections = [],
    wheel = ferry(),
    seam = bevel();
  const {offsets, carry} = counter ? placement('counter') : {offsets: [[0, 0, 0]]};
  const rise = counter ? offsets[0][1] : 0,
    low = {position: metres([0, rise, 0])};
  const extra = counter ? {rear: port('input', metres([0, top, -bowl.rim]), [0, 0, -1])} : {};
  const drop = funnel(bowl, extra).instantiate('funnel', low);
  const m08 = bitModule(bit & 1).instantiate('A', low);
  const instances = [drop, m08],
    children = [Composition.fromInstances('Bit A', [drop, m08])];
  const connect = (a, out, b, input = 'in') =>
    connections.push({from: {component: a.id, port: out}, to: {component: b.id, port: input}});
  connect(drop, 'out', m08);
  let branch = m08;
  if (counter) {
    branch = bitModule(bit >> 1).instantiate('B', {position: metres(offsets[1])});
    const handoff = captureBowl(m08, branch, carry);
    connections.push(...handoff.connections);
    instances.push(handoff.bowl, branch);
    children.push(Composition.fromInstances('Bit B', [handoff.bowl, branch]));
  }
  for (const side of counter ? ['left', 'right', 'low'] : ['left', 'right']) {
    const lower = side === 'low',
      sign = side === 'left' ? -1 : 1;
    let last = lower ? m08 : branch,
      output = sign > 0 ? 'right' : 'left',
      yaw = -Math.PI / 2;
    const position = () => add(last.position, yawVector(last.component.ports[output].position, last.yaw));
    const stack = [],
      rails = [];
    function attach(name, def, group = rails) {
      const part = def.instantiate(side + '-' + name, {position: position(), yaw});
      instances.push(part);
      group.push(part);
      connect(last, output, part);
      last = part;
      output = 'out';
    }
    if (lower) {
      attach('lead', curveTrack({turn: -90, radius: lead * u}));
      yaw += Math.PI / 2;
    }
    const stages = counter && !lower ? 5 : 3;
    for (let stage = 1; stage <= stages; stage++) {
      if (stage > 1) attach('seam' + (stage - 1), seam, stack);
      attach('lift' + stage, wheel, stack);
    }
    const turn = curveTrack({turn: -sign * 90, radius: bend * u});
    function curve(i) {
      attach('bend' + i, turn);
      yaw += (sign * Math.PI) / 2;
    }
    curve(1);
    if (lower) attach('cross', straightTrack({length: position()[2] + (3.5 - bend) * u}));
    curve(2);
    const length = position()[lower ? 0 : 2] - bend * u;
    attach('back', ramp({length, drop: position()[1] - (bowl.top + rise) * u}));
    curve(3);
    attach('return', straightTrack({length: Math.abs(position()[lower ? 2 : 0]) - bowl.rim * u}));
    connect(last, 'out', drop, lower ? 'rear' : side);
    children.push(
      new Composition(side + ' return', [
        Composition.fromInstances('Lift stack', stack),
        Composition.fromInstances('Tracks', rails),
      ])
    );
  }
  const removed =
    cut === true ? instances.filter((i) => i.id.endsWith('-back')).map((i) => i.id) : cut ? [cut] : [];
  if (removed.some((id) => !instances.find((i) => i.id === id))) throw Error('No such component');
  if (disconnect && !connections.some((c) => disconnect === c.from.component + '.' + c.from.port))
    throw Error('No such wire');
  const kept = (i) => !removed.includes(i.id);
  const composition = removed.length
    ? Composition.fromInstances('Open loop', instances.filter(kept))
    : new Composition(counter ? 'Two-bit counter' : 'Loop', children);
  const circuit = new Circuit(instances.filter(kept), {
    composition,
    connections: connections.filter(
      (c) =>
        !removed.includes(c.from.component) &&
        !removed.includes(c.to.component) &&
        disconnect !== c.from.component + '.' + c.from.port
    ),
  });
  if (!circuit.physicalSupported) throw Error('Invalid elevation');
  return {...describeParts(circuit), counter, entry: circuit.port('funnel', 'drop').position};
}

// Contract only stateless, single-exit transport. Every declared arm must
// lead back to an ordinary M-08 inlet; an unwired or cycling path is an error.
// The third slot of a UMC switch is the absent Blind port.
export function ordinaryWires(circuit) {
  const bits = circuit.instances.filter((i) => i.component.probe?.binary);
  function target(lever, side) {
    const seen = new Set();
    let port = circuit.next(lever.id, side);
    while (port) {
      const {component: id, port: input} = port;
      const index = bits.findIndex((i) => i.id === id);
      if (index >= 0 && input === 'in') return 2 * index;
      if (seen.has(id) || circuit.initialState(id) !== null) break;
      seen.add(id);
      const step = circuit.pass(id, {id: 'B'}, input);
      port = circuit.next(id, step.output);
    }
    throw Error('No returning route from ' + lever.id + '.' + side);
  }
  return bits.flatMap((i) => [target(i, 'left'), target(i, 'right'), -4]);
}
