// Replay the 60 mm mounting study with its original component instances.
// Reuse the production clearance parameter and keep each installation intact.
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {gunzipSync} from 'node:zlib';
import {Circuit} from '../../../../../src/circuit.js';
import {Composition} from '../../../../../src/composition.js';
import {ferry} from '../../../../../src/components/ferry.js';
import {describeParts} from '../m08/assembly.mjs';
import {makeLoop} from '../loop/assembly.mjs';
import {trial} from '../loop/trial.mjs';
import {simpleExperiment, createSimple} from '../loop/simple.mjs';

function fit(base, gapMM) {
  const {circuit: old} = base;
  const wheels = new Map();
  for (const i of old.instances)
    if (i.component.name === 'FerryElevator') {
      const clearance = gapMM / 1000;
      const wheel = ferry({clearance, expectedDuration: i.component.expectedDuration});
      assert.deepEqual(wheel.ports, i.component.ports);
      assert(Math.abs(wheel.evidence.dimensions.inletClearance - clearance) < 1e-10);
      wheels.set(i.id, wheel.instantiate(i.id, i));
    }
  assert.equal(wheels.size, base.counter ? 13 : 1);
  const replace = (i) => wheels.get(i.id) ?? i;
  const tree = (c) =>
    c instanceof Composition
      ? new Composition(c.name, c.children.map(tree))
      : Composition.leaf(replace(c.instance));
  const circuit = new Circuit(old.instances.map(replace), {...old, composition: tree(old.composition)});
  return {...base, ...describeParts(circuit)};
}

async function counter({gapMM, bit}) {
  const make = (opts) => fit(makeLoop(opts), gapMM);
  const {pass, time, reason, component, events} = await trial({counter: true, bit, make}, 4);
  const laps = events.filter((e) => e.lap).map((e) => e.bit);
  return {summary: {gapMM, bit, pass, time, reason, component, laps}, events};
}
async function loop({gapMM, material, target}) {
  const rig = await createSimple({material, mode: 'physics', base: fit(simpleExperiment(), gapMM)});
  try {
    let s = rig.snapshot();
    while (s.laps < target && s.status === 'running' && s.current.time < 80) s = rig.step(32);
    return {
      summary: {gapMM, material, target, laps: s.laps, status: s.status, seconds: s.current.time},
      events: rig.events,
    };
  } finally {
    rig.dispose();
  }
}

const reference = String(gunzipSync(readFileSync(new URL('./short.jsonl.gz', import.meta.url))))
  .trim()
  .split('\n')
  .map(JSON.parse);
assert.equal(reference.length, 34);
for (const row of reference) {
  const {summary: sample, events} = row;
  let tick = 0;
  for (const event of events) {
    assert(event.tick > tick);
    tick = event.tick;
  }
  const laps = events.filter((e) => e.lap);
  if (sample.material) {
    assert.equal(sample.laps, laps.length);
    assert(laps.every((e) => e.material === sample.material));
    if (sample.gapMM <= 13) assert.equal(sample.laps, sample.target);
  } else {
    assert.deepEqual(
      laps.map((e) => e.bit),
      sample.laps,
    );
    assert(laps.every((e, i) => e.bit === (sample.bit + i + 1) % 4));
    if (sample.gapMM <= 13) assert(sample.pass && laps.length === 4);
  }
  if (process.argv.includes('--replay')) {
    const result = await (sample.material ? loop : counter)(sample);
    assert.deepEqual(JSON.parse(JSON.stringify(result)), row);
  }
}
console.log('Short wheel worlds', reference.length);
