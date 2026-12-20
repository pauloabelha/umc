import test from 'node:test';
import assert from 'node:assert/strict';
import {createHash} from 'node:crypto';
import {makeExperiment} from '../src/simulator/catalog.js';
import {createSession} from '../src/simulator/session.js';
import {closedCounterFixture} from '../src/machine/closed-counter/fixture.js';

const digest=value=>createHash('sha256').update(JSON.stringify(value)).digest('hex');
test('closed CPU counter reproduces all B collision bodies, return checkpoints and release without a research runtime import',()=>{
  const {circuit,route,marble}=closedCounterFixture();
  // Generated independently using PREFLIGHT=1 on research/shared-toggle/counter-first-return-taper/replay.mjs.
  assert.equal(digest(circuit.bodies()),'54ba6a9e0da0d4fd9c3773ecd5a4b35a5178ccc5105a6d086177a28fed89816b');
  assert.equal(digest({points:route.points,index:route.index}),'db1545963602625e079ec0cbbcc86082ce27c6c55f2e5dcf006c20bf1ea7215f');
  assert.equal(digest(marble),'8372c435e063b8bf1633927e2dd32c2bbd57b6dd1b9f9029ae6874a7ff2a5182');
  assert.deepEqual(circuit.next('passive-return','out'),{component:'bit-0',port:'in'});
  assert.equal(circuit.bodies().filter(b=>b.drive).length,4);
  assert.equal(circuit.lattice,null,'fixture does not imply an integer semantic route');
});

test('CPU card stays CPU-only and confirms only a genuine collector–crest–reader–collector path',async()=>{
  const experiment=makeExperiment({component:'two-bit-counter-physical',scale:.25});
  assert.equal(experiment.circuit.scale,1);
  for(const mode of ['semantic','gpu'])await assert.rejects(createSession(experiment,mode),/Execution mode is unavailable/);
  const session=await createSession(experiment,'cpu');
  try{
    let current;
    for(let i=0;i<30*60;i++){
      const snapshot=await session.step();
      assert.equal(snapshot.result,null);
      current=snapshot.current;
      assert.equal(current.id,'counter-ball');
      if(current.counter?.completed===2)break;
    }
    assert.equal(current.counter.completed,2);
    assert.equal(current.counter.reentries,1);
    assert.deepEqual(current.counter.events.map(e=>[e.kind,e.time,e.word]),[
      ['completed',1.9479166666666667,'01'],['crest',17.20625,'01'],
      ['reentry',23.573958333333334,'01'],['completed',27.029166666666665,'10']]);
  }finally{await session.dispose();}
  const prior=makeExperiment({component:'two-bit-counter'});
  assert.deepEqual(prior.entry.modes,['semantic']);
  assert.equal(prior.circuit.physicalSupported,false);
});
