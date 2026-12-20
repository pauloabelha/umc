// Emit the same CSV as Trace.lean using the repository's real route engine.
import assert from 'node:assert/strict';
import {resolve} from 'node:path';
import {pathToFileURL} from 'node:url';

const root = resolve(process.argv[2] ?? '.');
const fromRoot = path => import(pathToFileURL(resolve(root, path)).href);
const {pairedEntry, pairedToggleSwitches} = await fromRoot('src/machine/paired-toggle-switches.js');
const {SemanticExecution} = await fromRoot('src/simulator/semantic-execution.js');

function* words(n) {
  if (n === 0) {
    yield '';
    return;
  }
  for (const tail of words(n - 1)) {
    yield 'A' + tail;
    yield 'B' + tail;
  }
}

function outputCode({component, output}) {
  assert.ok(['zero', 'one'].includes(output), `Nonpublic terminal exit: ${output}`);
  return component + (output === 'one' ? '1' : '0');
}

for (let length = 0; length <= 6; length++) {
  for (const word of words(length)) {
    for (const bit of [false, true]) {
      const circuit = pairedToggleSwitches({bit});
      const marble = {id: 'proof-trace'};
      let states = {A: bit, B: bit};
      const outputs = [];
      if (word.length) {
        const run = new SemanticExecution(circuit, [{marble, ...pairedEntry(word[0])}]);
        for (const [i, caller] of [...word].entries()) {
          const other = pairedEntry(caller).component;
          if (i > 0) run.reenterMarble(marble.id, other, 'lineIn');
          const mid = run.step();
          assert.equal(mid.results.length, 0);
          assert.deepEqual(mid.componentStates, {[caller]: states[caller], [other]: !states[other]});
          const end = run.step();
          assert.equal(end.nextEventTime, null);
          assert.equal(end.results.length, 1);
          assert.equal(end.results[0].marble.id, marble.id);
          outputs.push(outputCode(end.results[0]));
          states = end.componentStates;
        }
      }
      console.log(`${+bit},${word},${outputs.join(';')},${+states.A}${+states.B}`);
    }
  }
}
