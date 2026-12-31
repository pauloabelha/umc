// An observer, never part of the wiring. Compare every ready-state transition
// with the abstract operation, including auxiliary state, helper identities,
// repeat requests, and individual socket cuts on paths known to use them.
import assert from 'node:assert/strict';
import {rfBit, rfDecjz} from './rf-bit.mjs';
import {roomNode} from './room.mjs';
import {transitionCases} from './table.mjs';
import {VTechBuilder} from './physical-plan.mjs';

const bits = (n, width) => n.toString(2).padStart(width, '0');
const data = xy => Number(xy[0] !== xy[1]);
const word = s => data(s.slice(0, 2)) * 2 + data(s.slice(2));
const make = xy => rfBit(+xy[0], +xy[1]);
const token = {id:'caller', material:'C'};
const held = s => s.held ?? Object.values(s.children).flatMap(held);
const cases = n => transitionCases(n, 'protocol');
const numbers = {rows:0, calls:0, cuts:0};
const layers = {RF:make('00'), Guard:rfDecjz()};
const records = {};

function readNode(node, state) {
  const map = new Map();
  function visit(s) {
    if (s.children) Object.values(s.children).forEach(visit);
    else map.set(s.id, s.value);
  }
  visit(state);
  return [...node.probe.digits].reverse().map(([id]) => map.get(id)).join('');
}
const ready = new Map();
function execute(node, run, inlet) {
  const before = readNode(node, run.state);
  const residents = held(run.state);
  const arrivals = {[inlet]:[token]};
  const result = run.run(arrivals);
  numbers.calls++;
  assert(result.ready);
  assert.deepEqual(Object.values(result.outputs).flat(), [token]);
  const exit = node.outputs.find(p => result.outputs[p].length);
  assert.strictEqual(result.outputs[exit][0], token);
  assert.equal(held(run.state).length, residents.length);
  held(run.state).forEach((v, i) => assert.strictEqual(v, residents[i]));
  const after = readNode(node, run.state);
  const guard = node.id === 'Guard';
  // The length of the pose string distinguishes a Guard from a single bit.
  if (!ready.has(after)) ready.set(after, (guard ? rfDecjz(after) : make(after)).initialState());
  assert.deepEqual(run.state, ready.get(after));
  const steps = result.paths.filter(w => w.token === token).map(w => w.to)
    .filter(s => guard ? /^[AB]\.(READ|FLIP)$/.test(s) : /^[XY]\.[SL]$/.test(s));
  if (guard) {
    const n = word(before);
    assert.equal(exit, n ? 'Decremented' : 'Zero');
    assert.equal(word(after), Math.max(n-1, 0));
    assert.deepEqual(steps, n % 2 ? ['A.READ','A.FLIP'] : n ?
      ['A.READ','B.READ','B.FLIP','A.FLIP'] : ['A.READ','B.READ']);
  } else {
    const read = inlet === 'READ';
    assert.equal(exit, read ? 'R' + data(before) : 'Done');
    assert.equal(data(after), data(before) ^ Number(!read));
    assert.equal(after, read ? '0' + data(before) : String(1-Number(before[0])) + before[1]);
    assert.deepEqual(steps, !read ? ['X.L'] : before[0] === '1' ?
      ['X.S','Y.S'] : ['X.S','Y.L','X.S','Y.S']);
  }
  return {after, exit, steps, result};
}

for (const node of Object.values(layers)) {
  const guard = node.id === 'Guard';
  const observed = cases(node);
  const cuts = new Map();
  const examples = [];
  assert.equal(observed.length, guard ? 16 : 8);
  for (const c of observed) {
    assert(!c.error && c.arrivals.length === 1 && c.exits.length === 1);
    const fresh = guard ? rfDecjz(c.before) : make(c.before);
    const run = new VTechBuilder(fresh).semantic();
    const inlet = c.arrivals[0].port;
    const {after, exit, steps, result} = execute(fresh, run, inlet);
    assert.equal(after, c.after);
    assert.equal(exit, c.exits[0].port);
    for (const w of result.paths) if (!cuts.has(w.from))
      cuts.set(w.from, () => fresh.session().run({[inlet]:[token]}, {cut:w.from}));
    const flips = result.events.filter(e => e.id.endsWith('/D')).map(e =>
      [e.id.slice(0,-2),e.token.material,e.before.value,e.after.value]);
    const switches = result.paths.filter(w => w.token === token && /(^|\/)[XY]\.[SL]$/.test(w.to));
    assert.equal(flips.length, switches.length);
    flips.forEach(([part, material, old, value], i) => {
      assert.equal(switches[i].to, part + '.' + (material === 'C' ? 'S' : 'L'));
      assert.equal(value, 1-old);
    });
    examples.push({before:c.before,inlet,after,exit,steps,flips});
    numbers.rows++;
  }
  // The direct/Blind paths exercised above may not reach all helper paths
  // inside the parent. Test all observed wires including the outermost ones.
  for (const {from} of node.wires) assert(cuts.has(from), from);
  for (const [from, run] of cuts) {
    assert.throws(run, /Disconnected output/, from);
    numbers.cuts++;
  }
  records[node.id] = {examples,wires:node.wires.map(w => [w.from,w.to]),cuts:cuts.size};
}
for (let pair = 0; pair < 4; pair++) {
  const board = make(bits(pair, 2));
  for (let op = 0; op < 64; op++) {
    const session = board.session();
    for (const bit of bits(op, 6)) execute(board, session, bit === '1' ? 'FLIP' : 'READ');
  }
}
for (let n = 0; n < 16; n++) {
  const board = rfDecjz(bits(n, 4));
  const run = board.session();
  for (let i = 0; i < 6; i++) execute(board, run, 'in');
}
function order(node, calls) {
  const s = node.session();
  const out = [];
  for (const port of calls) {
    const result = s.run({[port]:[token]});
    assert(result.ready);
    out.push(node.outputs.find(k=>result.outputs[k].length));
  }
  return {out,state:s.state};
}
for (const [node,a,b,expectA,expectB] of [
  [roomNode('D',0),['S','L'],['L','S'],['1','Lexit'],['Lexit','0']],
  [rfBit(),['READ','FLIP','READ'],['FLIP','READ','READ'],['R0','Done','R1'],['Done','R1','R1']],
]) {
  const u = order(node,a), v = order(node,b);
  assert.deepEqual(u.out,expectA);
  assert.deepEqual(v.out,expectB);
  assert.deepEqual(u.state,v.state);
  records[node.id] ??= {};
  records[node.id].exchange = [[a,u.out],[b,v.out]];
  assert.notDeepEqual([...u.out].sort(),[...v.out].sort());
}
console.log(JSON.stringify(process.argv.includes('--records') ? records : numbers));
