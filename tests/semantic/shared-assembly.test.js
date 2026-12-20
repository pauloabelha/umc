import test from 'node:test';
import assert from 'node:assert/strict';
import {makeLatticeExperiment} from '../../src/simulator/lattice-experiment.js';
import {SemanticExecution} from '../../src/simulator/semantic-execution.js';

// Observer regression only: these are synthetic samples bracketing an output,
// not a claim that the actual ball took that output on this start state.
test('reader semantics and physical observation name the same ports but choose independently',()=>{
  const fixture=makeLatticeExperiment({closed:false},{initialState:'left'});
  const {circuit}=fixture;
  const entrance=circuit.port('gate','in');
  const left=circuit.port('gate','left'), right=circuit.port('gate','right');
  const e=new SemanticExecution(circuit,[{component:'gate',marble:{id:'m'}}]);
  assert.deepEqual(e.locateMarble('m').cell,entrance.cellFace.cell);
  assert.equal(e.step().results[0].output,'left');
  assert.deepEqual(left.cellFace,{cell:[0,0,1],face:'west'});
  const [x,y,z]=right.position;
  const observed=fixture.observe({position:[x-.001,y+.02,z],time:0},
    {position:[x+.001,y+.02,z],time:.001});
  assert.equal(observed.output,'right','observer must not take the predicted semantic branch');
  assert.deepEqual(observed.portCellFace,right.cellFace);
});
