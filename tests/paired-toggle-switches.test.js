import test from 'node:test';
import assert from 'node:assert/strict';
import {pairedToggleSwitches, pairedEntry} from '../src/machine/paired-toggle-switches.js';
import {SemanticExecution} from '../src/simulator/semantic-execution.js';

const marble = {id: 'm'};
const at = caller => ({marble, ...pairedEntry(caller)});

test('Fig. 15 arbitrary pair order preserves caller and returns old bit', () => {
  for (const initial of [false, true]) for (const word of ['AA','AB','BA','BB','AABBABABA']) {
    const circuit = pairedToggleSwitches({bit:initial});
    assert.equal(circuit.level,1);
    assert.equal(circuit.physicalSupported,false);
    assert.throws(() => circuit.bodies(), /No collision geometry/);
    const run = new SemanticExecution(circuit,[at(word[0])]);
    let bit = initial;
    for (const [i,caller] of [...word].entries()) {
      const other = pairedEntry(caller).component;
      if (i) run.reenterMarble(marble.id,other,'lineIn');
      const mid = run.step();
      assert.deepEqual(mid.componentStates,{[caller]:bit,[other]:!bit});
      assert.equal(mid.results.length,0);
      const end = run.step();
      assert.equal(end.results.length,1);
      assert.equal(end.results[0].component,caller);
      assert.equal(end.results[0].output,bit ? 'one' : 'zero');
      assert.equal(end.results[0].marble.id,marble.id);
      bit = !bit;
      assert.deepEqual(end.componentStates,{A:bit,B:bit});
    }
  }
});

test('each broken bridge causes incomplete passage, not a public success', () => {
  for (const bit of [false,true]) for (const caller of ['A','B']) {
    const other = pairedEntry(caller).component;
    const run = new SemanticExecution(pairedToggleSwitches({bit,disconnectFrom:other}),[at(caller)]);
    const end = run.step();
    assert.equal(end.nextEventTime,null);
    assert.equal(end.results.length,1);
    assert.equal(end.results[0].component,other);
    assert.equal(end.results[0].output,'lineOut');
    assert.deepEqual(end.componentStates,{[caller]:bit,[other]:!bit});
  }
});
