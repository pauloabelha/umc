// Read-only descriptions. All simulation steps and admissions stay in the controller.
import {describe} from './library/index.mjs';
import {lessons, room} from './model.mjs';
import {decodedState} from './reader-model.mjs';
import {roomStart, parked} from '../../papers/umc-course/engine/one-barrel-net.mjs';
import {NORMAL, ZERO_OR_WRAP} from '../../papers/umc-course/primitives/two-bit.mjs';
import * as pair from '../../papers/umc-course/primitives/bidirectional-two-bit.mjs';
import * as six from '../../papers/umc-course/primitives/fixed-wiring-six.mjs';

const chapters = new Map(lessons.map((lesson) => [lesson.id, lesson]));
// The underflow demonstration uses the same DEC board.
chapters.set('direct-problem', {
  ...chapters.get('direct-dec'),
  id: 'direct-problem',
  title: 'The DECJZ problem',
  example: [0],
});
export function initialChapter(id) {
  return chapters.get(id) ?? chapters.get('direct-bit');
}
export function chapterFor(id) {
  const chapter = chapters.get(id);
  if (!chapter) throw new Error('Unknown lesson ' + id);
  return chapter;
}

const titles = {
  bit: 'Bit',
  loop: 'Loop',
  not: 'NOT',
  and: 'AND',
  or: 'OR',
  nand: 'NAND',
  if: 'IF',
  adder: '2-bit adder',
  jump: 'Jump',
  inc: 'INC · compiled',
  dec: 'DEC · compiled',
  decjz: 'DECJZ · compiled',
};
const explanations = {
  not: 'A stays unchanged. The program tests A and flips Y only when A is zero. Y starts at zero and is decoded at a completed instruction boundary.',
  'direct-fixed-counter':
    'PDF pages 47–49 and 57 · six switches, three paired bits. Both operations use exactly the printed fixed wiring. The third bit is cleared at every public exit. The selected exit is observed from the marble path.',
  'direct-bidirectional':
    'Two switches per bit, one fixed wire table. Select INC or DEC and an initial word. Each request uses the same four switches and preserves both bits and pending helpers between requests.',
};
const exits = {
  inc: {[ZERO_OR_WRAP]: 'OVERFLOW'},
  dec: {[ZERO_OR_WRAP]: 'UNDERFLOW'},
  decjz: {[NORMAL]: 'DECREMENTED', [ZERO_OR_WRAP]: 'ZERO'},
};
const registers = {bidirectional: pair, 'fixed-counter': six};
const inlets = ['Branch', 'Blind'];
const width = (lesson) => Math.max(...lesson.inputs.map(([n]) => n.toString(2).length));

export function inputChoices(lesson) {
  const bits = width(lesson);
  return lesson.inputs.map((tuple, index) => ({
    index,
    label:
      typeof tuple[1] === 'string'
        ? tuple[1].toUpperCase() + ' from ' + tuple[0].toString(2).padStart(bits, '0')
        : tuple.join(', '),
    selected: JSON.stringify(tuple) === JSON.stringify(lesson.example),
  }));
}

function contact(e, shown) {
  if (e.kind === 'rocker')
    return {
      bit: e.bit,
      log: 'B · ' + e.path.join(' → ') + ' · ' + e.oldPose + ' → ' + e.newPose,
    };
  return {
    bit: e.room.bit,
    contact:
      `Room ${e.site} · ${e.part} · ${e.marble} · ${e.who}` + (e.idle ? ' · pending helper return' : ''),
    route:
      'Exact local routes: ' +
      [...e.ingressIds, ...e.routeIds]
        .map((i) => room.routes[i].from + ' → ' + room.routes[i].to)
        .join(' / '),
    log: `Contact ${shown} · ${e.part} · room ${e.site}`,
  };
}

export function presentRun(run) {
  const {lesson, net, n, u} = run;
  const {direct, id} = lesson;
  const hasRooms = net.kind !== 'ordinary-rockers';
  const register = registers[direct];
  const selectable = direct === 'shared';
  const repeating = selectable || direct === 'loop' || direct === 'counter';
  const bits = width(lesson);
  const component = describe(run);
  return {
    component,
    // Translate stable port ids at the engine boundary only.
    inlet: run.input[1] ?? component.inputs[0],
    request: (port) => component.entryLines?.[port] ?? port,
    direct: Boolean(direct),
    construction: direct ? 'direct' : 'compiled',
    hasRooms,
    expanded: Boolean(direct && hasRooms),
    expandable: n.initial.length <= 2,
    title: lesson.title ?? titles[id],
    source: run.m?.source ?? 'Direct component wiring. This construction has no MarbleC source.',
    assembly: run.m?.assembly ?? 'Direct UMC component. This construction has no Marbly instruction.',
    explanation:
      explanations[id] ??
      (direct
        ? 'This direct UMC circuit has no compiler source. Every branch is a wire, and the observed bit belongs to a real model component.'
        : 'The source is compiled through the adjacent compilers. Values are decoded only at completed instruction boundaries.'),
    admitted: run.m ? 'Restarted at PC 0 with retained data.' : 'New marble · retained state',
    get routeKey() {
      if (id === 'direct-problem') {
        if (run.done && net.cursor === ZERO_OR_WRAP)
          return 'Underflow leaves 11. Run again through the only inlet.';
        return run.laps > 1
          ? 'Read the actual exit. The ordinary inlet cannot distinguish a repair.'
          : 'Try 00, then send a second marble.';
      }
      if (selectable) return 'Choose an inlet for each request. Arrows show the next connection.';
      return run.m?.retained ? 'Retained image · declarations were loaded only once.' : '';
    },
    boundary({data}) {
      const decoded = decodedState(run, data);
      return {
        value: decoded.y ?? (id === 'adder' ? decoded.a : data),
        variables:
          Object.entries(decoded)
            .map(([k, v]) => k + ' = ' + v)
            .join(' · ') || 'Retained pose word: ' + data.toString(2).padStart(bits, '0'),
      };
    },
    detail(i, displayBits) {
      const out = Array.from(n.wire.slice(3 * i, 3 * i + 3), (x) =>
        x < 0 ? 'exit ' + x : 'room ' + (x >> 1) + ' ' + inlets[x & 1],
      );
      const name = u.hardware?.names?.[i] ?? u.names?.[i] ?? 'direct component';
      return `Room ${i} · ${name} · pose=${1 - displayBits[i]} · outlets: ${out.join(' | ')}`;
    },
    roomState(event, active, bit, stage) {
      if (!event)
        return active ? roomStart(net.cursor & 1, bit, stage) : {...parked(bit, stage), control: null};
      return event.idle ? {...event.room, control: null} : {...event.room};
    },
    contact,
    crossing(a, calls) {
      const site = hasRooms ? 'room' : 'seesaw';
      return `Crossing ${calls} · ${site} ${a.site} ${a.entrance} pose:${1 - a.old}→${1 - a.bit} · exit ${a.out} → ${a.next}`;
    },
    checkpoint({pc}) {
      return (
        'Last completed instruction/loop boundary · ' +
        (pc == null ? '' : 'PC ' + pc + ' · ') +
        `contacts + debt = ${net.contacts} + ${net.debt} = ${net.baseCost}`
      );
    },
    get result() {
      const pass = 'PASS · UMC and VTech semantics agree';
      if (repeating)
        return pass + ' · ' + run.laps + (run.laps === 1 ? ' boundary' : ' boundaries') + ' observed';
      let suffix = exits[direct]?.[net.cursor];
      if (register) {
        const name = Object.keys(register.exits).find((key) => register.exits[key] === net.cursor);
        suffix = {inc: 'INCREMENTED', dec: 'DECREMENTED'}[name] ?? name?.toUpperCase();
      }
      return suffix ? pass + ' · ' + suffix : pass;
    },
  };
}

const labels = {
  bit: ['A'],
  loop: ['Laps'],
  not: ['A'],
  and: ['A', 'B'],
  or: ['A', 'B'],
  nand: ['A', 'B'],
  if: ['A'],
  adder: ['A', 'B'],
  jump: ['X'],
  inc: ['N'],
  dec: ['N'],
  decjz: ['N'],
};
export function inputModel(lesson) {
  return lesson.inputs[0].flatMap((value, index) => {
    const domain = [...new Set(lesson.inputs.map((a) => a[index]))];
    if (typeof value === 'string') return [];
    return {
      index,
      bitNames: lesson.direct && domain.length > 2 ? ['A', 'B'] : null,
      name: lesson.direct
        ? domain.length <= 2
          ? lesson.direct === 'shared'
            ? 'D'
            : 'A'
          : 'BA'
        : (labels[lesson.id]?.[index] ?? 'Input ' + (index + 1)),
      width: Math.max(1, Math.ceil(Math.log2(Math.max(...domain) + 1))),
      domain,
    };
  });
}
