// Generate the chapter examples from the same programs as the reader.
// Count one fresh execution per input. The audit also checks relaunches.
import assert from 'node:assert/strict';
import {createHash} from 'node:crypto';
import {readFileSync} from 'node:fs';
import {gunzipSync} from 'node:zlib';
import {newRun, programmed} from '../../../../lab/booklet/model.mjs';
import {upperTraces} from '../../../../lab/booklet/reader-model.mjs';

const file = new URL('../../../../lab/booklet/audit/evidence/crossings.json.gz', import.meta.url);
const {audits, policies} = JSON.parse(gunzipSync(readFileSync(file)));
assert.deepEqual(policies[0], {seed: 7, priority: 'control', idle: 'hold'});

function example(lesson, input, receipt) {
  const run = newRun(lesson, input, policies[0]);
  const {m, u, net} = run;
  upperTraces(run); // Also check the independent source interpreter against Marbly.
  assert.equal(net.cursor, receipt.entry);
  const bits = new Map();
  for (let i = 0; i < lesson.arch.dataBits; i++) {
    for (const base of u.hardware.copies['D' + i]) {
      bits.set(base, i);
      bits.set(base + 1, i);
    }
  }

  const first = [],
    steps = [],
    states = [];
  let previous = 0,
    dataVisit = null;
  while (!run.done) {
    const {pc} = run.observed;
    const {crossing, observed} = run.step();
    if (first.length < 8) first.push(crossing);
    if (!dataVisit && crossing.entrance === 'S' && bits.has(crossing.site)) {
      dataVisit = {...crossing, visit: net.calls, dataIndex: bits.get(crossing.site)};
    }
    if (steps.length === run.checkpoints) continue;
    const {pc: next, halt, data} = observed;
    steps.push({pc, next, halt, data, visits: net.calls - previous});
    previous = net.calls;
    states.push([net.cursor, data, net.calls, net.contacts, net.debt]);
  }

  assert.deepEqual(states, receipt.states);
  assert.equal(createHash('sha256').update(net.bits).digest('hex'), receipt.retained);
  return {
    input,
    source: m.source,
    assembly: m.assembly,
    steps,
    variables: m.variables,
    initial: m.initialData,
    final: run.observed.data,
    sites: u.initial.length,
    visits: net.calls,
    first,
    dataVisit,
    contacts: net.contacts,
    debt: net.debt,
  };
}

const programs = {};
for (const lesson of programmed) {
  const {id, inputs} = lesson;
  const {rows} = audits.find((a) => a.id === id);
  assert.equal(rows.length, inputs.length * policies.length);
  let totalVisits = 0;
  for (const input of inputs) {
    const key = JSON.stringify(input);
    const cases = rows.filter((row) => JSON.stringify(row.input) === key);
    assert.deepEqual(
      cases.map((r) => r.policy),
      policies.map((_, i) => i),
    );
    const result = example(lesson, input, cases[0].passes[0]);
    for (const row of cases) assert.equal(result.visits, row.passes[0].states.at(-1)[2]);
    if (key === JSON.stringify(lesson.example)) programs[id] = result;
    totalVisits += result.visits;
  }
  assert(programs[id], 'Missing example for ' + id);
  Object.assign(programs[id], {cases: inputs.length, totalVisits});
}
// Check both rows of the read in Chapter 10 against actual wire destinations.
// The second trial changes the stored instruction bit before entering the reader.
import {crossSL} from '../../engine/sl-network.mjs';
const read = newRun(programmed.find(({id}) => id === 'bit'), programs.bit.input);
assert.equal(read.net.cursor, 51);
assert.deepEqual([...read.net.bits.slice(24, 28)], [1, 1, 1, 1]);
for (const value of [1, 0]) {
  const bits = read.net.bits.slice();
  bits[24] = bits[25] = value;
  const initial = bits.slice();
  const path = [];
  let cursor = read.net.cursor;
  for (let i = 0; i < 8; i++) {
    const x = crossSL(read.u.wire, bits, cursor);
    path.push([x.site, x.entrance, x.out]);
    cursor = x.next;
  }
  const sites = value ? [25, 24, 26, 27, 24, 25, 27, 26] : [25, 24, 24, 25, 27, 26, 26, 27];
  const exits = value ? [1, 1, 0, 0] : [0, 1, 1, 0];
  assert.deepEqual(path, sites.map((s, i) => i % 2 ? [s, 'S', exits[i >> 1]] : [s, 'L', 2]));
  assert.equal(cursor, value ? 229 : 43);
  assert.deepEqual(bits, initial);
}
console.log(JSON.stringify(programs));
