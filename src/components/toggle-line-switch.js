import {Component} from '../component.js';

const port = (direction, position, normal = [1, 0, 0]) =>
  ({direction, position, normal, up: [0, 1, 0]});

// Ideal port coordinates in metres only. No collision geometry or settling model.
export function toggleLineSwitch(bit = false) {
  if (typeof bit !== 'boolean') throw new TypeError('Expected Boolean bit');
  return new Component({
    name: 'Toggle line / toggle switch',
    ports: {
      lineIn: port('input', [-.05, 0, .01], [-1, 0, 0]),
      lineOut: port('output', [.05, 0, .01]),
      switchIn: port('input', [.05, 0, -.01]),
      zero: port('output', [-.05, 0, -.01], [-1, 0, 0]),
      one: port('output', [-.05, 0, -.03], [-1, 0, 0]),
    },
    expectedDuration: 1, // virtual seconds, not measured
    initialState: bit,
    evidence: {kind: 'abstract route model', source: 'Ani et al., Fig. 3(e)'},
    physicalSupported: false,
    physical: () => { throw new Error('No collision geometry for ideal gadget'); },
    semantic({input, marble, state}) {
      if (input !== 'lineIn' && input !== 'switchIn') throw new Error('Unknown entry');
      return {marble, output: input === 'lineIn' ? 'lineOut' : state ? 'one' : 'zero', state: !state};
    },
  });
}
