// Test-only fault injection. The placed graph and production result decoder
// remain unchanged. Identical routes and HALT do not imply identical arithmetic.
import assert from 'node:assert/strict';
import {Circuit} from '../../../src/circuit.js';
import {makeCollectorAdder,collectorAdderResult} from './collector-adder-machine.mjs';
import plan from './collector-adder2-plan.json' with {type:'json'};

function run() {
  const machine=makeCollectorAdder(2,3,{plan,width:2});
  const events=[];
  while(machine.assembly.cursor) {
    events.push(machine.assembly.step());
    assert.ok(events.length<=399);
  }
  const last=events.at(-1);
  return {events, result:collectorAdderResult(machine,last), state:machine.assembly.state,
          manifest:machine.assembly.manifest};
}

const normal=run();
assert.equal(normal.result,5);
assert.equal(normal.events.length,399);
assert.equal(normal.events[204].component,'s2');
assert.equal(normal.events[204].before,'left');
assert.equal(normal.events[204].after,'right');

// In this isolated test process only, replace the transition result at s2.
// Keep the actual Circuit.pass routing, ports, timing and marble, but retain
// the old state. No production API or live state setter is added.
const original=Circuit.prototype.pass;
let writesSuppressed=0;
let mutant;
try {
  Circuit.prototype.pass=function(id,marble,input,state) {
    const result=original.call(this,id,marble,input,state);
    if(id==='s2') {
      writesSuppressed++;
      assert.equal(state,'left');
      assert.equal(result.output,'left');
      return {...result,state};
    }
    return result;
  };
  mutant=run();
} finally {
  Circuit.prototype.pass=original;
}

const route=e=>[e.component,e.input,e.output,e.next,e.halted];
assert.equal(writesSuppressed,1);
assert.deepEqual(mutant.manifest,normal.manifest);
assert.deepEqual(mutant.events.map(route),normal.events.map(route));
assert.equal(mutant.events[204].after,'left');
assert.deepEqual(mutant.state,{...normal.state,s2:'left'});
assert.equal(mutant.result,1);
assert.equal(mutant.events.at(-1).component,'b1');
assert.equal(mutant.events.at(-1).output,'left');
assert.equal(mutant.events.at(-1).halted,true);
assert.equal(run().result,5);
console.log(JSON.stringify({normal:normal.result,mutated:mutant.result,
  identicalRouteVisits:normal.events.length,writeSuppressedAt:205,
  terminal:'b1/left',sameManifest:true,normalRestored:true}));
