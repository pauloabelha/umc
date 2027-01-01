import {TransitionError} from '../../../../../src/transition-error.js';

// Local room contacts. Material travels with the marble. A merger discards
// the inlet distinction, never this material or an external continuation.
export function sort(material) {
  if (material === 'B') return 'helper';
  if (material === 'C') return 'control';
  throw Error('Unknown marble material');
}

export function merge(side) {
  if (side !== 'left' && side !== 'right') throw Error('Unknown merge inlet');
  return 'out';
}

// The course admits one of each role. No assertion about a physical
// threshold for same-material pairs is implicit in this partial contract.
export function barrel(first, second = null) {
  if (first !== 'B' && first !== 'C') throw Error('Unknown first arrival');
  if (second === null) return null;
  if ((second !== 'B' && second !== 'C') || first === second) throw new TransitionError('Expected a mixed pair', 'Mixed pair required');
  return 'out';
}

// Bind each physical part's contact rule once. The recursive interpreter
// and the independent first-exit ledger both use this same function.
const single = contact => (input, first, second) => {
  if (input !== 'in') throw Error('Unknown inlet ' + input);
  return contact(first, second);
};
const transport = single(() => 'out');
const contacts = {
  'M-03': merge,
  'M-18': single(barrel),
  'M-56': single(sort),
  'T-08': transport,
  'T-17': transport,
  'B-01': transport,
};

export function deviceContact(kind) {
  if (!Object.hasOwn(contacts, kind)) throw Error('Missing leaf ' + kind);
  return contacts[kind];
}

export function deviceOutlet(kind, input, first, second = null) {
  return deviceContact(kind)(input, first, second);
}
