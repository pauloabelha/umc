import {boards, boardFor} from './library/boards.mjs';
import {relaunch} from './audit/relaunch.mjs';
import bit from '../../papers/umc-course/lessons/bit.mjs';
import loop from '../../papers/umc-course/lessons/loop.mjs';
import not from '../../papers/umc-course/lessons/not.mjs';
import and from '../../papers/umc-course/lessons/and.mjs';
import or from '../../papers/umc-course/lessons/or.mjs';
import nand from '../../papers/umc-course/lessons/nand.mjs';
import iff from '../../papers/umc-course/lessons/if.mjs';
import adder from '../../papers/umc-course/lessons/adder.mjs';
import jump from '../../papers/umc-course/lessons/jump-source.mjs';
import dec from '../../papers/umc-course/lessons/dec.mjs';
import inc from '../../papers/umc-course/lessons/inc.mjs';
import decjz from '../../papers/umc-course/lessons/decjz.mjs';
import {compileForwardMarbleCToMarbly} from './forward-compiler.mjs';
import {compileMarbleCToMarbly} from '../../papers/umc-course/engine/vertical-slices/compilers/marblec-to-marbly.mjs';
import {compileMarblyToUMC} from '../../papers/umc-course/engine/vertical-slices/compilers/marbly-to-umc.mjs';
import {compileUMCToVTech} from '../../papers/umc-course/engine/vertical-slices/compilers/umc-to-vtech.mjs';
import {runMarbly} from '../../papers/umc-course/engine/vertical-slices/engines/marbly.mjs';
import {BitCPU} from '../../papers/umc-course/engine/bit-cpu.mjs';
import {compileRockerNet, RockerNet} from './rocker-net.mjs';
import {LeafNet} from './audit/leaf-net.mjs';
import {compareCrossing, equalBits} from '../../papers/umc-course/engine/one-barrel-net.mjs';
import {crossSL} from '../../papers/umc-course/engine/sl-network.mjs';
import {elaborateRoom} from '../../papers/umc-course/engine/room-topology.mjs';
import {circuits} from '../../papers/umc-course/primitives/two-bit.mjs';

export const programmed = [bit, loop, not, and, or, nand, iff, {...adder, resultField: 'a'},
  {...jump, compile: compileForwardMarbleCToMarbly}, inc, dec, decjz];
const twoBit = Object.keys(circuits).map((id) => ({
  id: 'direct-' + id,
  title: circuits[id].title + ' · direct',
  inputs: [[0], [1], [2], [3]],
  example: [boards[id].example],
  direct: id,
}));
const oneBit = [
  {id: 'direct-bit', title: 'Bit · rocker', direct: 'bit', inputs: [[0], [1]], example: [0]},
  {id: 'direct-loop', title: 'Loop · rocker', direct: 'loop', inputs: [[0], [1]], example: [0]},
  {
    id: 'direct-shared',
    title: 'Shared switch · two meetings',
    direct: 'shared',
    inputs: [[0], [1]],
    example: [0],
  },
];
const bidirectional = {
  id: 'direct-bidirectional',
  title: 'Shared INC / DEC · direct',
  direct: 'bidirectional',
  inputs: [0, 1, 2, 3].flatMap((value) => ['inc', 'dec'].map((op) => [value, op])),
  example: [1, 'inc'],
};
const fixedCounter = {
  id: 'direct-fixed-counter',
  title: 'Shared INC / DECJZ · six switches',
  direct: 'fixed-counter',
  inputs: [0, 1, 2, 3].flatMap((value) => ['inc', 'decjz'].map((op) => [value, op])),
  example: [0, 'decjz'],
};
export const direct = [oneBit[0], oneBit[1], ...twoBit, oneBit[2], fixedCounter, bidirectional];
export const lessons = [...direct, ...programmed];
export const room = elaborateRoom();
export function newRun(lesson, input, schedule = {seed: 7, priority: 'control', idle: 'hold'}) {
  let m, u, n, cpu, ideal, reference, expectedResult;
  const protocol = boardFor(lesson);
  if (lesson.direct && !protocol) throw Error('Missing direct execution contract');
  if (protocol) {
    const cfg = protocol.initial(input[0], input[1]);
    u = {...cfg};
    n = {...cfg};
    ideal = {bits: cfg.initial.slice(), cursor: cfg.entry};
    expectedResult = protocol.expected(input[0], cfg.entry, input[1]);
  } else {
    const source = lesson.source?.(input);
    m = source
      ? (lesson.compile ?? compileMarbleCToMarbly)(
          source,
          lesson.arch,
        )
      : {
          schema: 'marbly-bit-isa/v1',
          architecture: lesson.arch,
          assembly: lesson.assembly,
          initialData: input[0],
          variables: {x: {offset: 0, width: 1}},
        };
    m = {...m, source};
    u = compileMarblyToUMC(m);
    n = compileUMCToVTech(u);
    cpu = new BitCPU(u.hardware, u.initial);
    cpu.cursor = u.entry;
    reference = runMarbly(m);
    expectedResult = lesson.expected(input);
    if (reference.final.data !== expectedResult) throw Error('Reference disagrees with lesson');
  }
  const net = protocol?.place
    ? new RockerNet(compileRockerNet(n), protocol.place(input[0]))
    : new (protocol?.net ?? LeafNet)(n.wire, n.initial, n.entry, {
        ...schedule,
        roomTemplate: n.roomTemplate ?? room,
        terminalCount: n.terminalCount ?? 2,
      });
  let operation = input[1],
    stopAt = 12;
  let checkpoints = 0,
    laps = 0,
    initialValue = input[0],
    previousEntry = n.entry,
    done = false,
    observed = cpu ? cpu.observe() : {data: initialValue, pc: null, halt: false},
    lastCross = null;
  function step() {
    if (done) throw Error('Run already ended');
    if (net.calls >= 1000000) throw Error('Crossing budget exceeded');
    const events = [];
    const a = net.step((e) => {
      if (e.kind === 'rocker') {
        events.push(e);
        return;
      }
      const {routeIds} = e;
      if (!routeIds.length) throw Error('No native route');
      events.push({...e, routeIds});
    });
    let b;
    if (cpu) b = cpu.step();
    else {
      b = crossSL(u.wire, ideal.bits, ideal.cursor);
      ideal.cursor = b.next;
    }
    compareCrossing(b, a);
    if (!equalBits(net.bits, cpu ? cpu.bits : ideal.bits)) throw Error('Retained store differs');
    net.balance();
    lastCross = a;
    if (cpu && (cpu.cursor < 0 || cpu.pcByEntry.has(cpu.cursor))) {
      observed = cpu.observe();
      const ref = reference.steps[checkpoints++];
      if (!ref || Object.keys(ref).some((k) => ref[k] !== observed[k]))
        throw Error('Instruction checkpoint differs');
      done = observed.halt;
      if (done && (observed.data !== expectedResult || checkpoints !== reference.steps.length))
        throw Error('Final result differs');
    } else if (
      !cpu &&
      (net.cursor < 0 ||
        (protocol.repeat && net.cursor === n.entry) ||
        protocol.select)
    ) {
      const exp = protocol.expected(initialValue, previousEntry, operation),
        value = protocol.decode(net.bits);
      if (net.cursor !== exp.exit || value !== exp.value) throw Error('Direct circuit boundary differs');
      initialValue = value;
      previousEntry = net.cursor;
      laps++;
      observed = {data: value, pc: null, halt: !protocol.repeat};
      done = !protocol.repeat || laps === stopAt;
    }
    return {events, crossing: a, observed: {...observed}, done};
  }
  const register = protocol?.register;
  function enterRegister(request) {
    if (!Object.hasOwn(register.entries, request)) throw Error('Invalid register request');
    net.balance();
    operation = request;
    ideal.cursor = previousEntry = net.cursor = register.entries[operation];
  }
  // A new request selects an inlet. Neither the stored poses nor any
  // outstanding helper motion is overwritten on the way back in.
  function admit(request = operation) {
    if (cpu && done) {
      ({m, reference, observed, expectedResult} = relaunch(m, cpu, net, n.entry));
      checkpoints = 0;
      done = false;
      return;
    }
    if (!protocol || !done || ideal.cursor !== net.cursor) throw Error('Not at a public boundary');
    if (protocol.repeat) {
      if (!protocol.select && net.cursor !== n.entry) throw Error('Return has not reached the inlet');
      stopAt += 12;
    } else if (register) {
      if (!Object.values(register.exits).includes(net.cursor)) throw Error('Not at a register exit');
      enterRegister(request);
    } else net.admit();
    ideal.cursor = previousEntry = net.cursor;
    observed = {...observed, halt: false};
    done = false;
  }
  return {
    lesson,
    protocol,
    input,
    get m() {
      return m;
    },
    u,
    n,
    net,
    step,
    admit,
    // The same request is used by Run, Step and Finish. Only the first
    // request can choose the starting entry without a prior exit.
    begin(inlet) {
      if (net.calls && !done) throw Error('Request still in flight');
      if (protocol?.select) this.selectInlet(inlet);
      else if (done) admit(inlet);
      else if (register) enterRegister(inlet);
    },
    selectInlet(line) {
      if (!protocol?.select?.includes(line) || ideal.cursor !== net.cursor)
        throw Error('No such inlet');
      net.balance();
      ideal.cursor = previousEntry = net.cursor = line;
      stopAt = laps + 1;
      done = false;
    },
    get observed() {
      return observed;
    },
    get done() {
      return done;
    },
    get reference() {
      return reference;
    },
    get lastCross() {
      return lastCross;
    },
    get checkpoints() {
      return checkpoints;
    },
    get laps() {
      return laps;
    },
    get expectedResult() {
      return expectedResult;
    },
  };
}
