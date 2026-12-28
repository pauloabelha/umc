import {bits, ar} from './shared.mjs';
export default {
  id: 'jump',
  arch: ar(2, 4),
  inputs: bits.map((x) => [x]),
  source: ([x]) => `bit x = ${x};\ngoto done;\nflip(x);\ndone:\nhalt();`,
  expected: ([x]) => x,
  example: [1],
};
