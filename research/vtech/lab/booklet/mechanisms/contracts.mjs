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
  if ((second !== 'B' && second !== 'C') || first === second) throw Error('Expected a mixed pair');
  return 'out';
}
