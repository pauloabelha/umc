import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import test from 'node:test';
import {gunzipSync} from 'node:zlib';
import {toggleLineSwitch} from '../src/components/toggle-line-switch.js';

function receipts(name) {
  const url = new URL(`../research/shared-toggle/transverse/${name}.jsonl.gz`, import.meta.url);
  return gunzipSync(readFileSync(url)).toString().trim().split('\n').map(row => JSON.parse(row));
}

test('the centered physical passages agree with the two-inlet primitive', () => {
  const gate = toggleLineSwitch();
  const totals = {tracks:0, shelves:0};
  const marble = {id:'marble'};
  const named = {left:'zero', right:'one', through:'lineOut'};
  for (const row of receipts('center')) {
    if (row.cut) continue;
    let state = row.bit === 'right';
    for (const [i,call] of row.calls.entries()) {
      const {run,exits} = call;
      assert.equal(exits.length,1);
      const [exit] = exits;
      const physical = row.design === 'tracks' ?
        (exit.lane === 'lower' ? 'through' : exit.side) : exit.port;
      // Use only the observed side and transverse coordinate to predict
      // which channel receives the marble. No launch label enters this rule.
      const sorted = run.exit.mm[2] < 90 ? 'through' : run.exit.side;
      assert.equal(sorted,physical);
      assert.equal(run.initial > 0,state);
      const input = row.word[i] === 'T' ? 'lineIn' : 'switchIn';
      const expected = gate.semantic({input,marble,state});
      assert.equal(named[physical],expected.output);
      assert.equal(run.flips,1);
      assert.equal(run.final > 0,expected.state);
      state = expected.state;
      totals[row.design]++;
    }
  }
  assert.deepEqual(totals,{tracks:288,shelves:288});
});

test('without the shelves all offset approaches reach the common tray', () => {
  const unsorted = receipts('offset').filter(r => r.control === 'no-shelves');
  assert.equal(unsorted.length,72);
  for (const row of unsorted) {
    assert.equal(row.calls.length,4);
    for (const {run,exits} of row.calls) {
      assert.equal(run.flips,1);
      assert.deepEqual(exits.map(e => e.port),['through']);
    }
  }
});
