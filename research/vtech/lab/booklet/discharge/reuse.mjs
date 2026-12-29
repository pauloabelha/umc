// Regression through the actual booklet installations. One world per row.
// --record [indices...] writes JSON Lines. --replay [indices...] also steps
// the solver. By default compare measured traces to fresh leaf executions.
// --pilots checks the pre-change controls and exploratory room measurements.
// The latter used the given clearanceMM/1000 as the large wheel's default.
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {gunzipSync} from 'node:zlib';
import {m03CollectorModel} from '../../m03-t10-model.mjs';
import {createSharedRoom} from '../joint-room/bank.mjs';
import {createCompactRoom} from '../compact-room/index.mjs';
import {makeCompact} from '../compact/assembly.mjs';
import {createLoop} from '../loop/index.mjs';
import {createSimple} from '../loop/simple.mjs';
import {installRoom, installedComponent} from '../room-installation.mjs';
import {createRoomSemantics} from '../shared-physics/semantic.mjs';

const bits = [0, 1];
const masses = {B: 0.002, C: 0.004};
const single = bits.flatMap((bit) =>
  Object.entries(masses).map(([material, mass]) => ({layout: 'one-bit', bit, material, mass, laps: 8})),
);
const atGap = (mm) => single.map((input) => ({...input, wheel: {clearance: mm / 1000}}));
const installedMM = 10;
const cases = [
  ...atGap(installedMM),
  ...['shared', 'compact', 'reference'].flatMap((layout) =>
    bits.map((bit) => ({layout, bit, word: 'hLLSS'})),
  ),
  ...bits.map((bit) => ({layout: 'shared', bit, word: 'hSSLL'})),
  ...['B', 'C'].map((material) => ({layout: 'loop', material, laps: 3})),
  ...bits.map((bit) => ({layout: 'six-wheel', bit, laps: 4})),
  ...[0, 1, 2, 3].map((bit) => ({layout: 'counter', bit, laps: 4})),
  // The wider guide opening admitted an escape on a C from the left arm.
  // Exercise both masses and both approach sides with unchanged initial drive.
  ...[8, 12, 14, 18].flatMap(atGap),
  {...single[3], wheel: {clearance: 0.02}},
  // Untapered M-03 controls keep precisely the same wheel.
  ...['hLLSS', 'hSSLL'].flatMap((word) =>
    bits.map((bit) => ({layout: 'shared', bit, word, throat: null})),
  ),
];
const wheels = {
  'one-bit': 1,
  shared: 8,
  compact: 19,
  reference: 58,
  loop: 1,
  'six-wheel': 6,
  counter: 13,
};

async function circulate({layout, laps, ...args}, mode) {
  const make = layout === 'one-bit' ? makeCompact : undefined;
  const rig =
    layout === 'loop'
      ? await createSimple({...args, mode})
      : await createLoop({...args, mode, make, counter: layout === 'counter'});
  try {
    assert.equal(rig.exp.bodies.filter((b) => b.drive).length, wheels[layout]);
    if (args.wheel?.clearance === installedMM / 1000) {
      // The screened assembly must be precisely the one the reader can run.
      const actual = makeCompact({bit: args.bit});
      for (const key of ['bodies', 'parts', 'entry', 'connections'])
        assert.deepEqual(rig.exp[key], actual[key]);
    }
    let row = rig.snapshot();
    while (row.status === 'running' && row.laps < laps) row = rig.step(mode === 'physics' ? 16 : 1);
    const {status, reason, current} = row;
    const {time, position, component} = current;
    return {status, reason, time, position, component, events: rig.events};
  } finally {
    rig.dispose();
  }
}

async function room({layout, bit, word, throat}, mode) {
  const rig =
    throat === undefined
      ? await installRoom(bit, layout)
      : layout === 'shared'
        ? await createSharedRoom(bit, {throat})
        : await createCompactRoom({bit, throat});
  try {
    assert.equal(rig.returnExp.bodies.filter((b) => b.drive).length, wheels[layout]);
    if (layout === 'shared' || layout === 'compact') {
      const profile = throat === null ? {} : {throat: throat ?? 0.019};
      const [bowl] = m03CollectorModel(profile).physical('M-03').bodies;
      const installed = rig.geometry.find((b) => b.id === 'merge3/bowl');
      assert.deepEqual(
        installed.vertices,
        bowl.shape.vertices.map((x) => x / 0.04),
      );
      assert.deepEqual(installed.indices, bowl.shape.indices);
    }
    const model = mode === 'physics' ? rig : createRoomSemantics(rig, bit, installedComponent(bit, rig));
    for (const c of word) {
      const args = c === 'h' ? ['B', 'helper'] : ['C', c];
      assert(model.canDrop(...args));
      model.drop(...args);
      while (model.status === 'running') model.step();
      if (model.status === 'fail') break;
    }
    return {history: model.history};
  } finally {
    rig.dispose();
  }
}

// Compare only measured planes. The B and C paths can overlap in time.
function ports(events, material, semantic = false) {
  return events
    .filter(
      (e) =>
        e.material === material &&
        (!semantic || /^(merge\d(?:\/bowl)?|B\/receiver|X\/strip|S[01]\/strip|[CDH])\./.test(e.port)),
    )
    .map((e) => e.port.replace(/\/(bowl|receiver|strip)\./, '.'));
}

function checkRoom({opts, history}, expected) {
  assert.equal(history.length, opts.word.length);
  let tick = 0;
  for (const [i, row] of history.entries()) {
    const ref = expected.history[i];
    assert(row.elapsed > 0);
    assert.equal(row.tick, tick + row.elapsed);
    assert(row.events.every((e) => e.tick > tick && e.tick <= row.tick));
    tick = row.tick;
    assert.equal(row.status, i ? 'pass' : 'waiting');
    assert(row.held && row.settled);
    for (const key of ['material', 'inlet', 'old', 'word', 'phase', 'exit', 'status', 'held', 'settled'])
      assert.deepEqual(row[key], ref[key]);
    for (const material of ['B', 'C'])
      assert.deepEqual(ports(row.events, material), ports(ref.events, material, true));
  }
}

function checkLoop({opts, status, events, reason, component, position}, expected) {
  const escaped = opts.wheel?.clearance >= 0.018 && opts.bit === 1 && opts.material === 'C';
  assert.equal(status, escaped ? 'failed' : 'running', reason);
  if (escaped) {
    assert.equal(reason, 'Marble escaped');
    assert.equal(component, 'lift');
    assert(position[1] < 0);
    assert.equal(events.at(-1).component, 'merge');
  }
  const trace = (rows) => rows.map((e) => [e.component, e.output, e.bit, e.lap, e.material, e.marble]);
  assert.deepEqual(
    trace(events),
    trace(escaped ? expected.events.slice(0, events.length) : expected.events),
  );
  assert.equal(events.filter((e) => e.lap).length, escaped ? 0 : opts.laps);
  for (const [i, e] of events.entries()) {
    assert(e.tick > (events[i - 1]?.tick ?? 0));
    if (e.component === 'A' || e.component === 'B') assert(e.ready);
    // At the funnel outlet the next impact may already be turning the rocker.
    // Its measured rest state at neck entry is the relevant precondition.
    if (opts.layout !== 'loop' && e.lap)
      assert(e.entry.ready && e.entry.tick < e.tick && e.entry.bit === e.bit);
  }
}

const [flag, ...ids] = process.argv.slice(2);
assert([undefined, '--record', '--replay', '--pilots', '--compare'].includes(flag));
const jobs = ids.length ? ids.map(Number) : cases.map((_, i) => i);
assert(
  jobs.every((i) => Number.isSafeInteger(i) && cases[i]),
  'Unknown trial',
);
const run = (opts, mode) => (opts.word ? room(opts, mode) : circulate(opts, mode));
const physics = async (opts) => ({opts, ...(await run(opts, 'physics'))});
function read(name) {
  const file = new URL(name + '.jsonl.gz', import.meta.url);
  return gunzipSync(readFileSync(file)).toString().trim().split('\n').map(JSON.parse);
}

if (flag === '--pilots' || flag === '--compare') {
  const profiles = read('other-rooms');
  const expected = [0.0195, 0.0205].flatMap((throat) =>
    cases
      .filter(
        ({layout, throat}) => throat === undefined && (layout === 'shared' || layout === 'compact'),
      )
      .map((opts) => ({...opts, throat})),
  );
  assert.deepEqual(
    profiles.map((r) => r.opts),
    expected,
  );
  for (const row of profiles) {
    const {opts, history} = row;
    if (flag === '--compare')
      assert.deepEqual(JSON.parse(JSON.stringify((await physics(opts)).history)), history);
    const semantic = await run(opts, 'semantic');
    const narrow = opts.throat === 0.0195;
    if (opts.layout === 'compact' && opts.bit === (narrow ? 0 : 1)) {
      const last = history.at(-1);
      assert.equal(last.status, 'fail');
      assert.equal(last.cause, 'incomplete route');
      assert.equal(last.held, narrow);
      assert.equal(history.length, narrow ? 3 : 2);
      assert.equal(last.events.at(-1).port, narrow ? 'S1.control' : 'merge3.out');
    } else checkRoom(row, semantic);
  }
  console.log('Alternative collector worlds', profiles.length);
}
if (flag === '--pilots') {
  const pilots = read('reuse-pilots');
  assert.equal(pilots.length, 46);
  assert.equal(pilots.filter((r) => r.shortClearanceMM === 12).length, 10);
  assert.equal(
    pilots.filter((r) => r.control === '69d10738c13dffd27cb54bfb67169461b91e8b01').length,
    20,
  );
  for (const row of pilots) {
    const {opts, clearanceMM, history} = row;
    // All pilot rooms predate the collector taper. Changing only wheel
    // clearance leaves the named apertures and local transition unchanged.
    const untapered = opts.layout === 'shared' || opts.layout === 'compact';
    const semantic = await run(untapered ? {...opts, throat: null} : opts, 'semantic');
    if (opts.layout === 'compact' && (clearanceMM === 12 || (clearanceMM === 10 && opts.bit === 1))) {
      const last = history.at(-1);
      const material = clearanceMM === 12 ? 'B' : 'C';
      assert.equal(history.length, 3);
      assert.equal(last.status, 'fail');
      assert.equal(last.cause, 'escaped');
      assert.equal(last.exit, null);
      assert(last.balls.some((b) => b.material === material && b.position[1] < -16));
      assert.equal(last.events.at(-1).port, 'merge3.out');
    } else if (opts.word) checkRoom(row, semantic);
    else checkLoop(row, semantic);
  }
  console.log('Wheel pilot worlds', pilots.length);
} else if (flag === '--record') {
  for (const i of jobs) console.log(JSON.stringify(await physics(cases[i])));
} else if (flag !== '--compare') {
  const rows = read('reuse');
  assert.deepEqual(
    rows.map((r) => r.opts),
    cases,
  );
  const totals = {
    worlds: jobs.length,
    laps: 0,
    calls: 0,
    screeningLaps: 0,
    untaperedCalls: 0,
    rejectedEscapes: 0,
  };
  for (const i of jobs) {
    const row = rows[i];
    const {opts} = row;
    if (flag === '--replay') assert.deepEqual(JSON.parse(JSON.stringify(await physics(opts))), row);
    const semantic = await run(opts, 'semantic');
    if (opts.word) {
      checkRoom(row, semantic);
      if (opts.throat === null) totals.untaperedCalls += opts.word.length - 1;
      else totals.calls += opts.word.length - 1;
    } else {
      checkLoop(row, semantic);
      if (row.status === 'failed') totals.rejectedEscapes++;
      else if (opts.wheel && opts.wheel.clearance !== installedMM / 1000)
        totals.screeningLaps += opts.laps;
      else totals.laps += opts.laps;
    }
  }
  console.log('Wheel reuse', totals);
}
