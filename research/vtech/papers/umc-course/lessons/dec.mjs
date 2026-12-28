import {ar} from './shared.mjs';

// Bounded programmed decrement, distinct from the two-rocker direct circuit.
export default {
  id: 'dec',
  arch: ar(4, 8),
  inputs: Array.from({length: 16}, (_, n) => [n]),
  source: ([n]) => `u4 n = ${n};\nn--;\nhalt();`,
  expected: ([n]) => (n + 15) % 16,
  example: [3],
};
