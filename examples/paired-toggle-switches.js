import {pairedToggleSwitches, pairedEntry} from '../src/machine/paired-toggle-switches.js';
import {SemanticExecution} from '../src/simulator/semantic-execution.js';

const [word = 'AAB', initial = '0'] = process.argv.slice(2);
if (!/^[AB]+$/.test(word) || !/^[01]$/.test(initial)) throw new Error('Usage: node examples/paired-toggle-switches.js [AAB] [0]');
const marble = {id: 'm'};
const execution = new SemanticExecution(pairedToggleSwitches({bit: initial === '1'}), [
  {marble, ...pairedEntry(word[0])},
]);
const outputs = [];
for (const [i,caller] of [...word].entries()) {
  if (i) {
    const {component, input} = pairedEntry(caller);
    execution.reenterMarble(marble.id, component, input);
  }
  for (let remaining = 2; remaining && !execution.snapshot().results.length; remaining--) execution.step();
  const [result] = execution.snapshot().results;
  if (!result || result.component !== caller || !['zero','one'].includes(result.output)) {
    throw new Error('Did not reach the expected public exit');
  }
  outputs.push({caller, output: result.output});
}
console.log(JSON.stringify({scope:'ideal route only', word, initial, outputs,
  events:execution.traceEvents(), final:execution.snapshot().componentStates}, null, 2));
