import test from 'node:test';
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {toggleLineSwitch} from '../src/components/toggle-line-switch.js';

const marble = {id: 'm'};
const primitive = toggleLineSwitch();

function runInputs(state, inputs) {
  const outputs = [];
  for (const input of inputs) {
    const result = primitive.semantic({input, marble, state});
    assert.equal(result.marble, marble);
    outputs.push(result.output);
    state = result.state;
  }
  return {outputs, state};
}

test('exchanging the two inputs changes the observed branch and restores the bit', () => {
  const S = 'switchIn';
  const T = 'lineIn';
  for (const bit of [false, true]) {
    const old = bit ? 'one' : 'zero';
    const flipped = bit ? 'zero' : 'one';
    assert.deepEqual(runInputs(bit, [S, T]), {outputs: [old, 'lineOut'], state: bit});
    assert.deepEqual(runInputs(bit, [T, S]), {outputs: ['lineOut', flipped], state: bit});
    assert.deepEqual(runInputs(bit, [S, S]), {outputs: [old, flipped], state: bit});
    assert.deepEqual(runInputs(bit, [S, T, S]), {outputs: [old, 'lineOut', old], state: !bit});
  }
});

// Read the literals from the certificate so there is only one wiring table.
function readFlag() {
  const file = new URL('../research/shared-toggle/universality/Flag.lean', import.meta.url);
  const source = readFileSync(file, 'utf8').replace(/\/-.*?-\/|--[^\n]*/gs, '');
  function definition(name) {
    const match = source.match(new RegExp(`^def ${name}\\b[^\\n]*?:=(.*?)(?=^\\S)`, 'ms'));
    assert.ok(match, `Missing definition ${name}`);
    return match[1].trim().replace(/\s+/g, ' ');
  }
  const template = definition('flag').split(' ');
  assert.deepEqual(template, ['ten', 'b', 'b', ...Array(8).fill('true'), 'false']);
  const bank = bit => template.slice(1, -1).map(x => x === 'b' ? bit : x === 'true');
  const graph = definition('flagGraph');
  const triple = /\((\d+),\s*(\d+),\s*(\d+)\)/g;
  assert.equal(graph.replace(triple, 'T'), 'ten' + ' T'.repeat(11));
  const wires = Array.from(graph.matchAll(triple), row => row.slice(1).map(Number));
  assert.deepEqual(wires.pop(), [3332, 3332, 3332]);
  const set = Number(definition('setPort'));
  const ask = definition('askPort').match(/^(\d+) \* j\.toNat$/);
  assert.ok(ask);
  const queries = [0, Number(ask[1])];
  assert.deepEqual([set, ...queries], [1, 0, 2]);
  return {bank, wires, set, queries};
}

test('all five Lean flag calls use only ten switches and restore every auxiliary bit', () => {
  const {bank, wires, set, queries} = readFlag();
  const touched = new Set();
  const outlet = {zero: 0, one: 1, lineOut: 2};
  function replay(port, bit) {
    const bits = bank(bit);
    let visits = 0;
    while (port < 3332) {
      assert.ok(visits < 100, 'No exit within the certified fuel');
      const site = Math.floor(port / 2);
      assert.ok(site < 10, `Entered padding at port ${port}`);
      touched.add(site);
      const input = port % 2 ? 'lineIn' : 'switchIn';
      const result = primitive.semantic({input, marble, state: bits[site]});
      assert.equal(result.marble, marble);
      bits[site] = result.state;
      port = wires[site][outlet[result.output]];
      visits++;
    }
    return {port, bits, visits};
  }
  assert.deepEqual(replay(set, false), {port: 3332, bits: bank(true), visits: 18});
  for (const [j, entry] of queries.entries()) {
    assert.deepEqual(replay(entry, false), {port: 3333 + j, bits: bank(false), visits: 10});
    assert.deepEqual(replay(entry, true), {port: 3335 + j, bits: bank(false), visits: 6});
  }
  assert.equal(touched.size, 10);
});
