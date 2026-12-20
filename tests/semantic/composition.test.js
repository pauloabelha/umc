import test from 'node:test';
import assert from 'node:assert/strict';
import {pairedToggleSwitches,pairedEntry} from '../../src/machine/paired-toggle-switches.js';
import {SemanticExecution} from '../../src/simulator/semantic-execution.js';

function* words(n) {
  if(n===0) {yield ''; return;}
  for(const rest of words(n-1)) for(const caller of ['A','B']) yield caller+rest;
}
const marble={id:'only-marble',payload:'preserve me'};
const entry=caller=>({marble,...pairedEntry(caller)});
for(const initial of [false,true]) test(`all caller words of length 1–6, initial bit ${initial}`,()=>{
  for(let len=1;len<=6;len++) for(const word of words(len)) {
    let bit=initial;
    const run=new SemanticExecution(pairedToggleSwitches({bit}),[entry(word[0])]);
    for(const [i,caller] of [...word].entries()) {
      const other=caller==='A'?'B':'A', message=`${+initial}:${word} at ${i}`;
      if(i) run.reenterMarble(marble.id,other,'lineIn');
      assert.deepEqual(run.occupants(other),[marble.id],message);
      const handoff=run.step();
      assert.deepEqual(handoff.componentStates,{[caller]:bit,[other]:!bit},message);
      assert.deepEqual(handoff.results,[],message);
      assert.deepEqual(run.occupants(other),[],message);
      assert.deepEqual(run.occupants(caller),[marble.id],message);
      const finish=run.step();
      assert.equal(finish.results.length,1,message);
      const [result]=finish.results;
      assert.equal(result.component,caller,message);
      assert.equal(result.output,bit?'one':'zero',message);
      assert.deepEqual(result.marble,marble,message);
      bit=!bit;
      assert.deepEqual(finish.componentStates,{A:bit,B:bit},message);
      assert.equal(finish.nextEventTime,null,message);
    }
  }
});

for(const cut of ['A','B']) test(`cut ${cut}: affected caller stops, other caller still works`,()=>{
  for(const initial of [false,true]) {
    const stoppedByCut=cut==='A'?'B':'A';
    const complete=other=>new SemanticExecution(pairedToggleSwitches({bit:initial,disconnectFrom:cut}),[entry(other)]);
    const bad=complete(stoppedByCut), stopped=bad.step();
    assert.equal(stopped.nextEventTime,null);
    assert.equal(stopped.results[0].output,'lineOut');
    assert.equal(bad.completedPassages(marble.id,stoppedByCut),0);
    const good=complete(cut);
    assert.equal(good.step().results.length,0);
    assert.equal(good.step().results[0].output,initial?'one':'zero');
  }
});
