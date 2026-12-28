import assert from 'node:assert/strict';
import {readFile, writeFile} from 'node:fs/promises';
import {makeLoop, ordinaryWires} from './assembly.mjs';
import {trial} from './trial.mjs';
import {newRun, lessons} from '../model.mjs';

const options = process.argv.slice(2);
const contacts = (e) => e.map(({component, output, bit, lap}) => [component, output, bit, lap]);
const take = options.indexOf('--shard');
const [worker, count] = take < 0 ? [0, 1] : options[take + 1].split('/').map(Number);
assert.ok(Number.isInteger(worker) && Number.isInteger(count) && worker >= 0 && worker < count);
let caseId = 0;

async function receipts(name, cases) {
  const path = new URL('./receipts/' + name + '.jsonl', import.meta.url);
  if (options.includes('--record')) {
    const rows = [];
    for (const [p, n] of cases) rows.push(JSON.stringify(await trial(p, n)));
    await writeFile(path, rows.join('\n') + '\n');
  }
  const rows = (await readFile(path, 'utf8')).trim().split('\n').map(JSON.parse);
  assert.deepEqual(
    rows.map((r) => [r.p, r.n]),
    cases
  );
  for (const r of rows) {
    const replay = options.includes('--replay') && caseId++ % count === worker;
    if (r.p.mode === 'semantic' || replay) assert.deepEqual(await trial(r.p, r.n), r);
  }
  return rows;
}

function affected(component, counter) {
  if (component.startsWith('left-')) return counter ? 3 : 1;
  if (counter && (component.startsWith('right-') || component.startsWith('B'))) return 1;
  return 0;
}

async function test(counter) {
  const label = counter ? 'counter' : 'loop',
    args = counter ? {counter: true} : {};
  const file = (name, cases) => receipts((counter ? 'counter-' : '') + name, cases);
  const poses = counter ? [0, 1, 2, 3] : [0, 1];
  const {parts, bodies, circuit, connections} = makeLoop(args);
  assert.equal(parts.length, counter ? 44 : 22);
  assert.equal(bodies.filter((b) => b.motion === 'kinematic').length, counter ? 13 : 6);
  assert.equal(bodies.filter((b) => b.motion === 'dynamic').length, counter ? 2 : 1);
  assert.equal(circuit.composition.instances.length, parts.length);
  assert.equal(connections.length, counter ? 46 : 23);
  assert.deepEqual(circuit.elevationIssues, []);
  for (const p of parts) {
    const src = circuit.instances.find((i) => i.id === p.id).component;
    assert.ok(src.evidence?.source && src.evidence?.scope);
    assert.ok(bodies.some((b) => b.owner === p.id));
  }
  const cuts = connections.map(({from, to}) => {
    const bit = affected(to.component, counter) || affected(from.component, counter);
    return [{...args, mode: 'semantic', bit, disconnect: from.component + '.' + from.port}, 1];
  });
  const semanticCases = poses.map((bit) => [{...args, mode: 'semantic', bit}, 12]).concat(cuts);
  const semantic = await file('semantic', semanticCases);
  for (const r of semantic.slice(poses.length)) {
    assert.equal(r.laps, 0);
    assert.equal(r.reason, 'Disconnected ' + r.p.disconnect);
    assert.throws(() => ordinaryWires(makeLoop(r.p).circuit), /No returning route/);
  }
  for (const bit of poses) {
    const lesson = lessons.find((l) => l.id === 'direct-' + label);
    const source = newRun(lesson, [bit]);
    assert.equal(source.m, undefined);
    assert.deepEqual(ordinaryWires(circuit), Array.from(source.u.wire));
    const trace = semantic[bit].events;
    assert.equal(trace.filter((e) => e.lap).length, 12);
    for (const e of trace) {
      if (e.component === 'A' || e.component === 'B') {
        const {crossing} = source.step();
        assert.equal(e.component, crossing.site ? 'B' : 'A');
        assert.equal(e.output, crossing.out ? 'right' : 'left');
        const store = source.net.poses.reduce((sum, v, i) => sum + (v << i), 0);
        assert.equal(e.bit, store);
      }
      if (e.lap) {
        assert.equal(e.bit, source.observed.data);
        assert.equal(source.net.cursor, 0);
      }
    }
    assert.equal(source.laps, 12);
  }

  const heights = counter ? [4.65, 4.8, 4.5] : [4.65, 4.8, 4.5, 4.28];
  const radii = counter ? [1.5, 1.4, 1.6] : [1.5, 1.3, 1.7];
  const branches = counter ? [0, 1, 3] : poses;
  const grid = await file(
    'grid',
    heights.flatMap((top) =>
      radii.flatMap((bend) => branches.map((bit) => [{...args, top, bend, bit}, counter ? 1 : 2]))
    )
  );
  const checks = [
    [{}, 8],
    [{x: 0.025, z: -0.025, delay: 0.25}, 4],
    [{x: -0.025, z: 0.025, delay: 0.75}, 4],
    [{hz: 1200}, counter ? 4 : 2],
  ];
  const validation = await file(
    'validation',
    checks.flatMap(([p, n], i) => (counter && i ? [0] : poses).map((bit) => [{...args, bit, ...p}, n]))
  );
  for (const r of [...grid, ...validation]) {
    if (r.p.top === 4.28) {
      assert.equal(r.reason, 'Marble escaped');
      continue;
    }
    assert.equal(r.pass, true);
    assert.equal(r.laps, r.n);
    assert.deepEqual(contacts(r.events), contacts(semantic[r.p.bit].events.slice(0, r.events.length)));
    assert.equal(r.events.filter((e) => e.lap).length, r.n);
    for (const e of r.events.filter((e) => e.lap)) {
      assert.ok(e.entry.ready && e.entry.tick < e.tick && e.entry.bit === e.bit);
    }
  }
  const missing = counter
    ? parts.slice(1).map((p) => [{...args, bit: affected(p.id, true), cut: p.id}, 1])
    : poses.flatMap((bit) =>
        parts.filter((p) => p.id.startsWith(bit ? 'left-' : 'right-')).map((p) => [{bit, cut: p.id}, 1])
      );
  if (!counter) missing.push([{bit: 0, cut: 'A'}, 1], ...poses.map((bit) => [{bit, cut: true}, 1]));
  const physical = await file('physical-cuts', missing);
  for (const r of physical) {
    assert.equal(r.laps, 0);
    assert.match(r.reason, /^(Marble escaped|Lap timeout)$/);
  }
  for (const {from, to} of connections)
    assert.ok(physical.some((r) => [from.component, to.component].includes(r.p.cut)));

  if (!options.includes('--replay') && !options.includes('--quick')) {
    for (const bit of branches) {
      const p = {...args, bit},
        n = counter ? 1 : 2;
      const r = await trial(p, n);
      assert.ok(r.pass);
      assert.deepEqual(r.events, grid[branches.indexOf(bit)].events);
      assert.equal((await trial({...p, cut: true}, 1)).reason, 'Marble escaped');
    }
  }
  console.log(label, {
    matchedLaps: 12 * poses.length,
    semanticCuts: cuts.length,
    gridPass: grid.filter((r) => r.pass).length,
    gridTotal: grid.length,
    validationLaps: validation.reduce((n, r) => n + r.laps, 0),
    physicalRemovals: physical.length,
  });
}

await test(false);
await test(true);
