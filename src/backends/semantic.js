import {Component} from '../component.js';
// A primitive may choose the result, not the identity of the passage.
export function passSemantically(instance, marble, input = 'in', {speed = 1, state = instance.component.initialState} = {}) {
  if (!Number.isFinite(speed) || speed <= 0) throw new Error('Invalid execution speed');
  const {component}=instance;
  const {inputs, outputs} = Component.describe(component);
  if (!inputs.includes(input)) throw new Error('Unknown semantic input');
  if (typeof marble?.id!=='string'||!marble.id) throw new Error('Semantic passage requires an identified marble');
  const id=marble.id;
  const result=component.semantic({input,marble,state:structuredClone(state)});
  if (result?.marble?.id!==id) throw new Error('A passage must preserve marble identity');
  if (!outputs.includes(result.output)) throw new Error('Unknown output');
  const duration=result.duration===undefined?component.expectedDuration/speed:result.duration;
  if (!Number.isFinite(duration)||duration<0) throw new Error('Invalid semantic passage duration');
  return {...result,mode:'semantic',component:instance.id,input,duration};
}
