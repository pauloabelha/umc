// Each board owns the fixture, admissible materials and interpretation of
// its exits. The bench only manages playback and the observation window.
import {makeCompact} from '../compact/assembly.mjs';
import {board, passage} from '../m08/board.mjs';
import {makeLoop} from '../loop/assembly.mjs';
import {ReusableDECJZNet} from '../decjz-contract.mjs';
import {connectedInstallation} from './installation.mjs';
import {initial, expected, fromNative, NORMAL, ZERO_OR_WRAP} from '../../../papers/umc-course/primitives/two-bit.mjs';
import * as paired from '../../../papers/umc-course/primitives/bidirectional-two-bit.mjs';
import * as fixed from '../../../papers/umc-course/primitives/fixed-wiring-six.mjs';
import {createLoop} from '../loop/index.mjs';
import {loopPolicy, counterPolicy, simplePolicy} from './optimize.mjs';

const masses = {B: 0.002, C: 0.004};
const pose = 'One retained rocker pose.';
const word = 'A is the low bit, B the high bit.';
const hinge = 'Hinge friction and capture apertures remain unmeasured.';
const singlePass = (kind, final = 'overflow') => ({
  final,
  caption: () => 'B · normal marble. Gravity and contact determine the exit. Hinge and receiver dimensions are estimates.',
  open: ({input, assembly}) => passage(kind, input, assembly),
});
function circulation(make, caption) {
  const variableMass = !!make;
  return {
    variableMass,
    caption: (material, physical) => physical
      ? caption(material)
      : 'One ' + material + ' marble. Step through each named outlet. A lap ends at the funnel neck.',
    open: ({input, assembly, mode, cut, material}) => createLoop({
      bit: input, mode, cut, material,
      counter: !make,
      make: cut ? make : () => assembly,
      ...(variableMass && {mass: masses[material]}),
    }),
  };
}

// Observe the intact circuit in a separate session, independent of cuts
// made to the installation and independent of the playback clock.
function visits(material) {
  const marble = {id: 'traveller', material};
  const {events} = this.semantic().run({drop: [marble]}, {limit: 64});
  return events.filter(e => e.id === 'A').slice(0, 4).map(e => [
    e.token.material,
    e.before.value + ' → ' + e.after.value,
    ...['left', 'right'].map(side => e.output === side ? e.emitted[0].material : '∅'),
    e.output === 'right' ? '0' : '1',
  ]);
}

// The independent reference and the contact engine see the same initial
// wiring. They advance their own state, checked at each public boundary.
function oneBit(wires, exit) {
  return {
    initial: value => ({
      wire: Int32Array.from(wires), initial: Uint8Array.of(1 - value), entry: 0, terminalCount: 3,
    }),
    expected: (value, cursor) => ({value: 1 - value, exit: exit(cursor)}),
    decode: bits => 1 - bits[0],
  };
}
function twoBit(kind, example, exitLabels) {
  return {
    initial: value => initial(kind, value),
    expected: value => expected(kind, value),
    decode: fromNative, example, exitLabels,
  };
}
function registerProtocol(register, file) {
  return {
    register,
    initial: (value, operation) => ({...register.initial(value, operation), names: register.names}),
    expected: (value, cursor, operation) => register.expected(value, operation),
    decode: register.decode,
    implementation: 'research/vtech/papers/umc-course/primitives/' + file,
    transition: 'The selected inlet chooses the operation on one fixed register.',
  };
}

export const boards = {
  bit: {
    ...oneBit([-2, -2, -4], () => -2), place: input => board('bit', input),
    kind: 'Bit', state: pose, single: true, limits: hinge,
    transition: 'Flip once and take the outlet of the new pose.',
    bench: singlePass('bit'),
  },
  loop: {
    ...oneBit([0, 0, -4], () => 0), repeat: true, place: bit => makeCompact({bit}),
    kind: 'One-bit loop', state: pose, source: 'compact/assembly.mjs',
    transition: 'Read the retained pose at each return to the inlet.',
    limits: 'The level Y, raised rim, supports and eight-pocket wheel are candidate parts.',
    feed: 'funnel', optimization: loopPolicy, visits,
    bench: circulation(makeCompact, m => 'One shared wheel · ' + masses[m] * 1000 +
      ' g marble. The Y guide, rim, mounts and wheel are experimental.'),
  },
  counter: {
    ...twoBit('counter', 1), repeat: true, place: bit => makeLoop({bit, counter: true}),
    kind: 'Two-bit counter', state: word, source: 'loop/assembly.mjs',
    transition: 'A carry tips B before the same marble returns to A.',
    limits: 'Lift clearances and stacked connectors are unmeasured.',
    feed: 'funnel', optimization: counterPolicy,
    bench: circulation(null, () =>
      'Candidate · thirteen powered lifts. Stock fit open. Some mating surfaces overlap.'),
  },
  inc: {
    ...twoBit('inc', 3, {[ZERO_OR_WRAP]: 'OVERFLOW'}), place: input => board('inc', input),
    kind: 'INC', state: word, limits: hinge,
    transition: 'A flips. A left exit carries to B. B leaving left signals overflow.',
    bench: singlePass('inc'),
  },
  dec: {
    ...twoBit('dec', 3, {[ZERO_OR_WRAP]: 'UNDERFLOW'}), place: input => board('dec', input),
    kind: 'DEC', state: word, limits: hinge,
    transition: 'A flips. A right exit borrows from B. B leaving right signals underflow.',
    bench: singlePass('dec', 'underflow'),
  },
  shared: {
    ...oneBit([1, 1, 0], cursor => 1 - cursor),
    repeat: true, select: [0, 1], inputLabel: 'D',
  },
  decjz: {
    ...twoBit('decjz', 0, {[NORMAL]: 'DECREMENTED', [ZERO_OR_WRAP]: 'ZERO'}),
    exits: {decremented: NORMAL, zero: ZERO_OR_WRAP},
    net: ReusableDECJZNet,
    installation: connectedInstallation,
    implementation: 'research/vtech/papers/umc-course/primitives/two-bit.mjs',
    transition: 'Borrow through the ordinary inputs. Blind visits repair zero after underflow.',
  },
  bidirectional: registerProtocol(paired, 'bidirectional-two-bit.mjs'),
  'fixed-counter': registerProtocol(fixed, 'fixed-wiring-six.mjs'),
};

export function boardFor(lesson) {
  return lesson.board ?? (Object.hasOwn(boards, lesson.direct) ? boards[lesson.direct] : undefined);
}

export const transportLoop = {
  optimization: simplePolicy,
  bench: {
    caption: () => 'Closed circuit · the same marble crosses the lift inlet on each lap.',
    async open({mode, cut, material, assembly, component}) {
      const {createSimple} = await import('../loop/simple.mjs');
      return createSimple({mode, cut, material, base: assembly, component});
    },
  },
};
