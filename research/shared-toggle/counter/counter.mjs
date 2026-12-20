import assert from 'node:assert/strict';

function bank(width, tagged) {
  const wire = {
    INC: 'B0T', DEC: tagged ? 'LF' : 'A0T',
    LF: 'A0T', LG: 'out:dec-positive', LH: 'out:overflow',
    LC0: 'LH', LC1: 'out:zero',
  };
  for (let i = 0; i < width; i++) {
    wire[`B${i}T`] = `A${i}S`;
    wire[`A${i}T`] = `B${i}S`;
    wire[`A${i}S0`] = 'out:inc-ok';
    wire[`A${i}S1`] = i + 1 === width ? (tagged ? 'LC' : 'out:wrap') : `B${i + 1}T`;
    wire[`B${i}S1`] = tagged ? 'LG' : 'out:dec-positive';
    wire[`B${i}S0`] = i + 1 === width ? 'B0T' : `A${i + 1}T`;
  }
  return wire;
}

function passage(wire, states, entry) {
  let port = wire[entry];
  const trace = [], seen = new Set();
  while (port && !port.startsWith('out:')) {
    const key = port.slice(0, -1), mode = port.at(-1);
    const configuration = port + ':' + Object.values(states).join('');
    if (seen.has(configuration)) return {exit:'cycle', trace};
    seen.add(configuration);
    assert.ok(Object.hasOwn(states, key));
    const old = states[key];
    states[key] = 1 - old;
    trace.push({port, old, next:states[key]});
    port = wire[mode === 'S' || mode === 'C' ? port + old : port];
  }
  return {exit:port ?? 'dead', trace};
}

function initialize(width, n) {
  const state = {L:0};
  for (let i = 0; i < width; i++) state[`A${i}`] = state[`B${i}`] = (n >> i) & 1;
  return state;
}

const words = [
  ['INC','DEC','DEC','INC'], ['DEC','DEC','INC','DEC'],
  ['INC','INC','INC','INC'], ['DEC','INC','DEC','INC'],
];
const counts = [];
for (const tagged of [false, true]) {
  let calls = 0, cuts = 0;
  for (let width = 1; width <= 3; width++) {
    const max = 2 ** width - 1;
    for (let start = 0; start <= max; start++) {
      for (const word of words) {
        let expected = start;
        const state = initialize(width, start);
        for (const entry of word) {
          const result = passage(bank(width, tagged), state, entry);
          const isInc = entry === 'INC';
          let wanted = isInc ? 'out:inc-ok' : 'out:dec-positive';
          if (isInc && expected === max) wanted = tagged ? 'out:overflow' : 'out:wrap';
          if (!isInc && expected === 0) wanted = tagged ? 'out:zero' : 'out:wrap';
          expected = isInc ? (expected + 1) % (max + 1) : Math.max(0, expected - 1);
          assert.equal(result.exit, wanted);
          assert.deepEqual(state, initialize(width, expected));
          calls++;
        }
      }
    }
    const cut = bank(width, tagged);
    delete cut[`B${width - 1}S0`];
    assert.equal(passage(cut, initialize(width, 0), 'DEC').exit, 'dead');
    cuts++;
  }
  counts.push({tagged, calls, cuts});
}
const decState = initialize(1,0), incState = initialize(1,1);
const wrapAlias = {
  decFromZero:passage(bank(1,false),decState,'DEC'),
  incFromMax:passage(bank(1,false),incState,'INC'),
  sameTerminalState:JSON.stringify(decState) === JSON.stringify(incState),
};
assert.equal(wrapAlias.decFromZero.exit, wrapAlias.incFromMax.exit);
assert.equal(wrapAlias.sameTerminalState,true);
console.log(JSON.stringify({counts,wrapAlias},null,2));
