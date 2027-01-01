import {typeLabels} from './materials.mjs';
import {describeTransport} from './transport.mjs';
export {initialState, step, startAt} from '../../../../../src/assembly.js';
import {Component} from '../../../../../src/component.js';
import * as paired from '../../../papers/umc-course/primitives/bidirectional-two-bit.mjs';
import * as fixed from '../../../papers/umc-course/primitives/fixed-wiring-six.mjs';
import {device} from './device.mjs';
import {roomNode, requestProtocol} from './room.mjs';

const folder = 'research/vtech/lab/booklet/';
const ordinary = {
  bit: ['Bit', 'Flip once and take the outlet of the new pose.'],
  loop: ['One-bit loop', 'Read the retained pose at each return to the inlet.'],
  counter: ['Two-bit counter', 'A carry tips B before the same marble returns to A.'],
  inc: ['INC', 'A flips. A left exit carries to B. B leaving left signals overflow.'],
  dec: ['DEC', 'A flips. A right exit borrows from B. B leaving right signals underflow.'],
};
function rockerBoard(run, id, exp) {
  const key = run.lesson.direct,
    [kind, transition] = ordinary[key],
    loop = !!exp.parts.find((p) => p.id === 'funnel');
  const source =
    folder + (key === 'loop' ? 'compact/assembly.mjs' : loop ? 'loop/assembly.mjs' : 'm08/board.mjs');
  return exp.circuit.contract({
    id,
    kind,
    transition,
    lessonId: id,
    source,
    typeLabels,
    single: key === 'bit',
    probe: {
      materialIndependent: true,
      laps: loop ? exp.circuit.connections
        .filter(({to}) => to.component === 'funnel')
        .map(({to}) => to.component + '.' + to.port) : undefined,
    },
    entries: loop ? {drop: 'funnel.drop'} : {in: 'A.in'},
    state: ['loop', 'bit'].includes(key)
      ? 'One retained rocker pose.'
      : 'A is the low bit, B the high bit.',
    geometry: 'The same placed parts and sockets as the contact model.',
    limits:
      key === 'loop'
        ? 'The level Y, raised rim, supports and eight-pocket wheel are candidate parts.'
        : loop
          ? 'Lift clearances and stacked connectors are unmeasured.'
          : 'Hinge friction and capture apertures remain unmeasured.',
    enrich(instance) {
      if (!instance.component) return {source};
      if (instance.component.name === 'M-08 Bit')
        return {
          typeLabels,
          probe: {binary: true, materialIndependent: true},
          initial: run.net.poses[instance.id === 'A' ? 0 : 1],
          state: 'One retained pose, 0 or 1.',
          transition: '0 → 1 via right. 1 → 0 via left.',
          geometry: 'M-08 hinged rocker with two receivers.',
          limits: 'The hinge axis, stops and friction are estimates.',
          source: folder + 'm08/assembly.mjs',
          lessonId: 'direct-bit',
        };
      return describeTransport(instance, source);
    },
  });
}

// Resolve the many-to-one junctions implicit in UMC addresses. They are
// logical uses of the Merge assembly. No stock placement is inferred here.
export function join(children, links) {
  const incoming = new Map(),
    wires = [];
  for (const [from, to] of links) {
    if (!incoming.has(to)) incoming.set(to, []);
    incoming.get(to).push(from);
  }
  let n = 0;
  for (const [to, sources] of incoming) {
    let level = sources;
    while (level.length > 1) {
      const next = [];
      for (let i = 0; i < level.length; i += 2) {
        if (i + 1 === level.length) {
          next.push(level[i]);
          continue;
        }
        const id = 'join' + n++;
        children.push(device('merge', id));
        wires.push({from: level[i], to: id + '.left'}, {from: level[i + 1], to: id + '.right'});
        next.push(id + '.out');
      }
      level = next;
    }
    wires.push({from: level[0], to});
  }
  return wires;
}

function network(run, id) {
  const {n, net, lesson} = run;
  const register =
    lesson.direct === 'bidirectional' ? paired : lesson.direct === 'fixed-counter' ? fixed : null;
  const entries = register?.entries ?? {in: n.entry};
  const exits = register
    ? Object.fromEntries(
        Object.entries(register.exits).map(([k, v]) => [k in entries ? k + '-done' : k, v]),
      )
    : lesson.direct
      ? {decremented: -2, zero: -3}
      : {halt: -2, fault: -3};
  const terminal = new Map(Object.entries(exits).map(([k, v]) => [v, id + '.' + k]));
  const scopes = net.bits.slice(),
    stages = net.stages.slice();
  const destination = (d) => (d < 0 ? terminal.get(d) : 'R' + (d >> 1) + (d & 1 ? '.L' : '.S'));
  const seedChildren = lesson.direct ? undefined : Array.from(net.pending, (i) => 'R' + i);
  return Component.compose({
    id,
    kind: lesson.title ?? 'Program · ' + id.toUpperCase(),
    lessonId: id,
    seedChildren,
    // Each inner array names the copies of one public digit, low first.
    // Work bits and phase levers stay at their initial values.
    probe: {
      ...requestProtocol,
      ...(lesson.direct
        ? {
            digits: register
              ? [
                  ['R0/D', 'R1/D'],
                  ['R2/D', 'R3/D'],
                ]
              : [['R0/D'], ['R1/D']],
          }
        : {rounds: 1}),
    },
    inputs: Object.keys(entries),
    inletLabels: Object.fromEntries(Object.keys(entries).map((k) => [k, k.toUpperCase()])),
    outputs: Object.keys(exits),
    outletLines: Object.freeze({...exits}),
    state: register
      ? 'Paired copies of each digit agree at a completed request.'
      : lesson.direct
        ? 'Two retained data levers and their resident helpers.'
        : 'The loaded program, data and working bits persist in the Shared Bits.',
    transition:
      lesson.direct === 'decjz'
        ? 'Borrow through the ordinary inputs. Blind visits repair zero after underflow.'
        : register
          ? 'The selected inlet chooses the operation on one fixed register.'
          : 'Follow the connected Shared Bit outlets until the program halts or the fault outlet is reached.',
    source: lesson.direct
      ? 'research/vtech/papers/umc-course/primitives/' +
        (register === paired ? 'bidirectional-two-bit' : register ? 'fixed-wiring-six' : 'two-bit') +
        '.mjs'
      : 'research/vtech/papers/umc-course/engine/bit-cpu.mjs',
    geometry: scopes.length + ' Shared Bits and the merge junctions implied by their addresses.',
    limits: 'This wiring is logical. The Shared Bits and connecting tracks still need physical assembly.',
    build() {
      const children = Array.from(scopes, (q, i) =>
        roomNode('R' + i, 1 - q, stages[i], n.roomTemplate, n.names?.[i]),
      );
      const links = Object.entries(entries).map(([input, d]) => [id + '.' + input, destination(d)]);
      n.wire.forEach((d, i) =>
        links.push(['R' + Math.floor(i / 3) + '.' + ['0', '1', 'Lexit'][i % 3], destination(d)]),
      );
      return {children, wires: join(children, links)};
    },
  });
}

export function describe(run, lessonId = run.lesson.id, assembly = run?.net?.assembly) {
  if (['merge', 'barrel', 'magnetic'].includes(lessonId)) return device(lessonId);
  if (lessonId === 'simple-loop')
    return assembly.circuit.contract({
      id: lessonId,
      kind: 'Simple Loop',
      probe: {load: 'elevator.in', laps: ['elevator.in'], materialIndependent: true},
      entries: {},
      exits: {},
      source: 'src/simulator/catalog.js',
      enrich: (part) => describeTransport(part, 'src/simulator/catalog.js'),
      lessonId,
      state: 'One circulating marble.',
      geometry: 'A wheel, four bends, three straights and one ramp in a single circuit.',
      limits:
        'The simulated wheel and ramp each span 60 mm vertically. Stock rise and connector fit require a separate layout.',
      transition: 'The wheel lifts the marble, then the rail returns it to the intake.',
    });
  if (assembly) return rockerBoard(run, lessonId, assembly);
  if (lessonId === 'direct-shared')
    return roomNode(lessonId, 1 - run.net.bits[0], run.net.stages[0], run.n.roomTemplate);
  return network(run, lessonId);
}
