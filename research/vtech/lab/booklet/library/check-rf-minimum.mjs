// Finite lower bound for serial RF components assembled from ideal Shared
// Bits and passive wires. No restrictions on poses between completed calls.
// Run with Node. Each surviving count refers to labelled wirings WITH starts.
import assert from 'node:assert/strict';

// Each cell i has sockets 2i (Branch) and 2i+1 (Blind). Its three arms
// are numbered 3i, 3i+1 and 3i+2. Passive wires and joins contract to the
// next socket or public exit. A permanently disconnected arm can be wired
// arbitrarily if unused, and fails the specification if reached.
function countSurvivors(n, outlets) {
  const sockets = 2 * n;
  const destinations = sockets + outlets;
  const poses = 2 ** n;
  const next = new Uint8Array(3 * n);
  const after = new Uint8Array(poses * sockets);
  const exit = new Int8Array(poses * sockets);
  const counts = [0, 0, 0, 0];
  let complete = 0;
  let uniqueEncoding = 0;
  let parityEncoding = 0;
  let exampleFound = false;
  let designated = 0;

  function follow(start, inlet) {
    let q = start;
    let socket = inlet;
    let seen = 0;
    while (socket < sockets) {
      // Up to 4 poses × 4 sockets in the two-cell search.
      const mark = 1 << (q * sockets + socket);
      if (seen & mark) return -1;
      seen |= mark;
      const cell = socket >> 1;
      q ^= 1 << cell;
      const arm = socket % 2 ? 2 : (q >> cell) & 1;
      socket = next[3 * cell + arm];
    }
    after[start * sockets + inlet] = q;
    return socket - sockets;
  }

  function check(initial, read, flip) {
    // Explore all call words by closure from a logical zero.
    // Each flag is a reachable pair of physical poses and expected logical bit.
    // This avoids assuming either a unique encoding or a reset of auxiliaries.
    let pairs = 1 << (2 * initial);
    counts[0]++;
    for (let length = 1; ; length++) {
      let reached = pairs;
      for (let j = 0; j < 2 * poses; j++) {
        if (!(pairs & (1 << j))) continue;
        const bit = j & 1;
        const base = (j >> 1) * sockets;
        // 2 exits: both calls reveal the old bit on the same pair.
        // 3 exits: READ reveals the bit and FLIP has a fixed Done exit.
        const flipExit = outlets === 2 ? bit : 2;
        if (exit[base + read] !== bit || exit[base + flip] !== flipExit) return;
        reached |= 1 << (2 * after[base + read] + bit);
        reached |= 1 << (2 * after[base + flip] + (bit ^ 1));
      }
      if (length <= 3) counts[length]++;
      if (reached === pairs) {
        // All reachable states satisfy both calls, so every longer word passes.
        for (let k = length + 1; k <= 3; k++) counts[k]++;
        break;
      }
      pairs = reached;
    }
    complete++;
    // Each physical state has a unique logical value, since READ is deterministic.
    // FLIP makes both logical values reachable. Two pairs mean exactly one
    // physical representation of each value, including any restored auxiliaries.
    const size = pairs.toString(2).replaceAll('0', '').length;
    if (size === 2) uniqueEncoding++;
    // Also test for one designated data pose, allowing other poses to vary.
    for (let i = 0; i < n; i++) {
      let dataPose = true;
      for (let j = 0; j < 2 * poses; j++) {
        if (!(pairs & (1 << j))) continue;
        const bit = j & 1;
        const pose = j >> 1;
        if ((((pose ^ initial) >> i) & 1) !== bit) dataPose = false;
      }
      if (dataPose) designated++;
    }
    // Masks correspond to (00,0), (01,1), (10,1), (11,0) or its complement.
    if (n === 2 && (pairs === 0b01101001 || pairs === 0b10010110)) parityEncoding++;
    if (n === 2 && outlets === 3 && initial === 0 && read === 0 && flip === 1
        && next.join(',') === '2,3,6,4,5,0') exampleFound = true;
  }

  for (let code = 0; code < destinations ** next.length; code++) {
    let remaining = code;
    for (let k = 0; k < next.length; k++) {
      next[k] = remaining % destinations;
      remaining = Math.floor(remaining / destinations);
    }
    for (let q = 0; q < poses; q++) {
      for (let a = 0; a < sockets; a++) exit[q * sockets + a] = follow(q, a);
    }
    // A direct READ exit cannot depend on stored data. A direct FLIP
    // exit cannot change stored data. A shared entry would make RR and
    // FR observationally identical, which every interface here forbids.
    for (let r = 0; r < sockets; r++) {
      for (let f = 0; f < sockets; f++) {
        if (r === f) continue;
        for (let initial = 0; initial < poses; initial++) check(initial, r, f);
      }
    }
  }
  assert.equal(counts[0], destinations ** (3 * n) * sockets * (sockets - 1) * poses);
  assert.equal(complete, parityEncoding);
  assert.equal(uniqueEncoding, 0);
  assert.equal(designated, 0);
  assert.equal(exampleFound, n === 2 && outlets === 3);
  return [...counts, complete];
}

console.log('cells, exits, labelled wiring/starts surviving lengths 0–3, all words');
for (const [n, outlets, expected] of [
  [1, 3, [500, 28, 0, 0, 0]],
  [2, 3, [5647152, 264528, 192, 16, 16]],
  [1, 2, [256, 52, 0, 0, 0]],
  [2, 2, [2239488, 467648, 432, 0, 0]],
]) {
  const counts = countSurvivors(n, outlets);
  assert.deepEqual(counts, expected);
  console.log(n, outlets, counts);
}
console.log('All surviving implementations use parity or its complement.');
console.log('None has a unique encoding or a designated data pose.');
