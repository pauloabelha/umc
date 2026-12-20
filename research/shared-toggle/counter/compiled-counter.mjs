import assert from 'node:assert/strict';

// Literal port mapping from the Lean three-blind module.
// F = blind A, G = blind B, H = blind C, common WRAP = branch.
const latchWire = {
  P0T:'P1S', P1T:'P0S', X0T:'X1S', X1T:'X0S',
  P0S0:'Y0T', P0S1:'out:zero', P1S0:'X1T', P1S1:'X1T',
  X0S1:'X0T', X0S0:'out:dec-positive', X1S1:'P0T', X1S0:'Y1T',
  Y0T:'Y1S', Y1T:'Y0S', Y0S1:'Y0T', Y0S0:'out:overflow',
  Y1S1:'P0T', Y1S0:'A0T',
};

function bank(width, tagged) {
  const wire = {INC:'B0T', DEC:tagged?'P0T':'A0T', ...(tagged?latchWire:{})};
  for (let i = 0; i < width; i++) {
    wire[`B${i}T`] = `A${i}S`;
    wire[`A${i}T`] = `B${i}S`;
    wire[`A${i}S0`] = 'out:inc-ok';
    wire[`A${i}S1`] = i + 1 === width ? (tagged ? 'P1T' : 'out:wrap') : `B${i + 1}T`;
    wire[`B${i}S1`] = tagged ? 'X0T' : 'out:dec-positive';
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
    port = wire[mode === 'S' ? port + old : port];
  }
  return {exit:port ?? 'dead', trace};
}

function initialize(width, n) {
  const state = {P0:0,P1:0,X0:1,X1:1,Y0:1,Y1:1};
  for (let i = 0; i < width; i++) state[`A${i}`] = state[`B${i}`] = (n >> i) & 1;
  return state;
}

const words = [
  ['INC','DEC','DEC','INC'], ['DEC','DEC','INC','DEC'],
  ['INC','INC','INC','INC'], ['DEC','INC','DEC','INC'],
];
const counts = [];
const primitiveCounts = {};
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
          if (tagged) {
            const passes = {'out:inc-ok':0,'out:overflow':12,'out:dec-positive':16,'out:zero':12};
            assert.equal(result.trace.filter(t=>/^[PXY]/.test(t.port)).length, passes[wanted]);
            const data = primitiveCounts[wanted] ??= {min:Infinity,max:0,n:0};
            data.min = Math.min(data.min,result.trace.length);
            data.max = Math.max(data.max,result.trace.length);
            data.n++;
          }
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
console.log(JSON.stringify({counts,primitiveCounts,wrapAlias},null,2));
