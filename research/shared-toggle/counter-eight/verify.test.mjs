import test from 'node:test';
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {gunzipSync} from 'node:zlib';
import {verify} from './verify.mjs';

const archive = new URL('./receipt.json.gz', import.meta.url);
const rows = JSON.parse(gunzipSync(readFileSync(archive)));

test('all starts, both rates and both interventions occur exactly once', () => {
  const seen = new Set();
  for (const row of rows) {
    const report = verify(row);
    assert.ok(report.pass, report.errors.join(', '));
    seen.add([row.initial, row.hz, row.control].join('/'));
  }
  assert.equal(rows.length, 16);
  for (const hz of [960,1920]) for (const control of ['intact','return-cut']) {
    for (let initial=0; initial<4; initial++) assert.ok(seen.has([initial,hz,control].join('/')));
  }
});

test('later passes require physical crossings, retention and the correct lane', () => {
  const intact = rows.find(r=>r.control==='intact');
  for (const change of [
    r => { r.events.findLast(e=>e.name==='reader').offset[0] = .015; },
    r => { r.events.findLast(e=>e.name==='reader').velocity[2] = -1; },
    r => { r.events.splice(r.events.findLastIndex(e=>e.name==='inlet3'),1); },
    r => { r.events.at(-2).name = 'wrong'; },
    r => { r.holds.at(-1).state ^= 1; },
    r => { r.changes.push([r.events.at(-1).tick+1, r.initial^1]); },
  ]) {
    const row = structuredClone(intact);
    change(row);
    assert.ok(!verify(row).pass);
  }
});

test('a cut with another return fails even if the first increment is correct', () => {
  const cut = structuredClone(rows.find(r=>r.control==='return-cut'));
  cut.events.push(rows[0].events.find(e=>e.name==='reader'));
  assert.ok(!verify(cut).pass);
});
