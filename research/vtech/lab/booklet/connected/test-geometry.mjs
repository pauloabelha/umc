import assert from 'node:assert/strict';
import {screen} from './geometry.mjs';

// A previous routing attempt interpenetrated the existing phase bank.
// Also check both installed rooms together under the independent phases.
const rejected = await screen(0, {lead: 0.13, loop: 0.33, elbow: 0.105, last: 0.105});
assert(rejected.hits.some((h) => h.a.includes('P-lift1') && h.b.includes('lift1')));
for (const [word, delay] of [
  [0, 0],
  [1, 0.25],
  [2, -0.25],
  [3, 0],
]) {
  const result = await screen(word, {delay});
  assert.deepEqual(result.hits, []);
  assert.equal(result.contacts, 612);
  assert(result.seams.every((h) => h.adjacent && h.overlap < 1e-7));
  console.log({word, delay, extent: result.size, contacts: result.contacts, seams: result.seams.length});
}
