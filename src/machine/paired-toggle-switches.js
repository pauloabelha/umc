import {Circuit} from '../circuit.js';
import {Composition} from '../composition.js';
import {toggleLineSwitch} from '../components/toggle-line-switch.js';

// Ani et al., Fig. 15: caller A takes B's line then A's switch; B the reverse.
export function pairedToggleSwitches({bit = false, disconnectFrom = null} = {}) {
  if (![null, 'A', 'B'].includes(disconnectFrom)) throw new Error('Unknown ablation');
  const primitive = toggleLineSwitch(bit);
  const instances = [primitive.instantiate('A'), primitive.instantiate('B', {position:[.1,0,0], yaw: Math.PI})];
  const connections = [['A', 'B'], ['B', 'A']].filter(([from]) => from !== disconnectFrom)
    .map(([from,to]) => ({from:{component:from,port:'lineOut'},to:{component:to,port:'switchIn'}}));
  return new Circuit(instances, {connections, composition: Composition.fromInstances('Paired toggle switches', instances)});
}

export function pairedEntry(caller) {
  if (caller !== 'A' && caller !== 'B') throw new Error('Unknown caller');
  return {component: caller === 'A' ? 'B' : 'A', input: 'lineIn'};
}
