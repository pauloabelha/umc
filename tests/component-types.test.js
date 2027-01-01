import test from 'node:test';
import assert from 'node:assert/strict';
import {Component} from '../src/component.js';
import {Circuit} from '../src/circuit.js';
import {straightTrack} from '../src/components/straight-track.js';
import {parallel, series, wire} from '../src/wiring.js';
import {mechanicalComponent} from '../src/mechanics/provider.js';

const token = (material, id = 'ball') => ({id, material});
function guide(id, types, options = {}) {
  return Component.leaf({
    id, inputs: ['in'], outputs: ['out'], inputTypes: {in: types}, outputTypes: {out: types},
    commutes: true,
    receive: ({token, held, value}) => ({output: 'out', emitted: [token], held, value}),
    ...options,
  });
}

test('a typed leaf validates its declaration, admissions and discharges', () => {
  const accepted = ['B'];
  const leaf = guide('gate', accepted);
  accepted.push('C');
  assert.deepEqual(leaf.describe().inputTypes.in, ['B']);
  assert.throws(() => leaf.outputTypes.out.push('C'), TypeError);
  for (const invalid of [[], ['C', 'C'], ['X'], null])
    assert.throws(() => guide('gate', invalid), /Invalid types/);
  assert.throws(() => guide('gate', ['B'], {inputTypes: {typo: ['C']}}), /declared ports/);
  assert.throws(() => leaf.semantic().run({in: [token('C')]}), /Unsupported material C at in/);
  const wrong = guide('wrong', ['B'], {outputTypes: {out: ['C']}});
  assert.throws(() => wrong.transitionTable(), /Unsupported material B at out/);
  assert.deepEqual(leaf.transitionTable('together').map(r => r.arrivals.map(a => a.token.material)), [['B','B']]);
});

test('wires accept subsets, aliases preserve exact contracts and tables respect each inlet', () => {
  const b = guide('one', ['B']), c = guide('two', ['C']), any = guide('all', ['B','C']);
  assert.throws(() => series('bad', b, c), /Incompatible port types/);
  assert.throws(() => series('bad', any, b), /Incompatible port types/);
  const pair = series('pair', b, any);
  assert.deepEqual(pair.inputTypes, {'one/in': ['B']});
  assert.deepEqual(pair.outputTypes, {'all/out': ['B','C']});
  const board = parallel('board', pair, c);
  assert.deepEqual(board.inputTypes, {'pair/one/in': ['B'], 'two/in': ['C']});
  assert.deepEqual(board.transitionTable().map(r => r.arrivals[0].token.material), ['B','C']);
  const [row] = board.transitionTable('together');
  assert.deepEqual(row.exits.map(e => e.token.material), ['C','B']);
  assert.throws(() => board.semantic().run({'pair/one/in': [token('C')]}), /Unsupported material/);
  assert.throws(() => wire('bad', [b], [], {inputTypes: {'one/in': ['C']}}), /Incompatible port types/);
  assert.throws(() => wire('bad', [b], [], {pending: {'one.in': [token('C')]}}).step(), /Unsupported material/);
});

test('load probes respect internal port types and avoid retained and pending identities', () => {
  const b = guide('one', ['B'], {held: [token('B', 'visitor0')]});
  const board = wire('board', [b], [], {
    pending: {'one.in': [token('B', 'visitor1')]}, probe: {load: 'one.in'},
  });
  const rows = board.transitionTable();
  assert.equal(rows.length, 1);
  assert.deepEqual(rows[0].arrivals[0].token, token('B', 'visitor2'));
  assert.deepEqual(rows[0].exits.map(e => e.token.id), ['visitor1', 'visitor2']);
  assert.throws(() => Component.startAt(board, 'one.in', token('C')), /Unsupported material/);
});

test('a clocked provider enforces the same material boundary as the ideal transition', () => {
  const event = material => ({
    port: 'in', time: 0,
    marble: {...token(material), position: [0,0,0], velocity: [1,0,0], spin: [0,0,0]},
  });
  const provider = mechanicalComponent({
    definition: guide('one', ['B']),
    transition: state => [{state, readyAt: 0, outputs: [{...event('C'), port: 'out'}]}],
  });
  assert.throws(() => provider.step({}, event('C')), /Unsupported material C at in/);
  assert.throws(() => provider.step({}, event('B')), /Unsupported material C at out/);
});

test('parts and placements compose directly with typed aliases and installed frames', async () => {
  const raw = new Component({
    ...straightTrack(), name: 'Typed', inputTypes: {in: ['B']}, outputTypes: {out: ['B']},
  });
  const a = raw.instantiate('a'), b = raw.instantiate('b', {position: raw.ports.out.position});
  for (const part of [raw, a]) Component.assertInterface(part, part.definition());
  const chain = series('chain', a, b);
  const projected = new Circuit([a, b], {
    connections: [{from: {component: 'a', port: 'out'}, to: {component: 'b', port: 'in'}}],
  }).contract({id: 'chain', entries: {'a/in': 'a.in'}, exits: {'b/out': 'b.out'}});
  Component.assertInterface(chain, projected);
  const group = Component.compose({
    id: 'group', inputs: ['start'], outputs: ['end'], children: [raw],
    wires: [{from: 'group.start', to: raw.id + '.in'}, {from: raw.id + '.out', to: 'group.end'}],
  });
  for (const board of [group, chain, projected, parallel('fan', a, b)]) {
    for (const values of Object.values(board.inputTypes)) assert.deepEqual(values, ['B']);
    for (const values of Object.values(board.outputTypes)) assert.deepEqual(values, ['B']);
    assert.equal(board.transitionTable().length, board.inputs.length);
  }
  assert.deepEqual(chain.semantic().run({'a/in': [token('B')]}).outputs, {'b/out': [token('B')]});
  const rig = await chain.physics();
  try {
    Component.assertInterface(chain, rig.component);
    rig.step();
  } finally {
    rig.dispose();
  }
});
