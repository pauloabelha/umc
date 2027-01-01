import assert from 'node:assert/strict';
import test from 'node:test';
import {Component} from '../src/component.js';
import {Circuit} from '../src/circuit.js';
import {ramp} from '../src/components/ramp.js';
import {straightTrack} from '../src/components/straight-track.js';
import {pathFixture} from '../src/fixture.js';
import {parallel, series} from '../src/wiring.js';

function settle(rig) {
  for (let step = 0; step < 5000 && rig.status === 'running'; step++) rig.step();
  assert.notEqual(rig.status, 'running');
  return rig.history.at(-1);
}

test('the same public action reaches its semantic and measured outlet across placements and groups', async () => {
  const track = straightTrack();
  const rotated = track.instantiate('sunken', {position: [0, -1, 0], yaw: Math.PI / 2});
  const pair = series('pair', track.instantiate('first'), track.instantiate('last', {position: [.3, 0, 0]}));
  const onlyC = new Component({...track, inputTypes: {in: ['C']}, outputTypes: {out: ['C']}});
  const board = parallel('board', pair, onlyC.instantiate('single', {position: [0, 0, 1]}));
  for (const node of [track, rotated, pair, board]) {
    const rig = await node.physics({scale: 2});
    try {
      const actions = node.admissions(rig);
      const {inputs, inputTypes} = node.describe();
      const choices = inputs.flatMap(port => inputTypes[port].map(material => ({port, material})));
      assert.deepEqual(actions.choices(), choices);
      assert.throws(() => actions.send(inputs[0]), /Specify a material/);
      assert.throws(() => actions.send('absent', 'C'), /Unknown inlet/);
      if (node === board) assert.throws(() => actions.send(inputs[1], 'B'), /Not ready/);
      for (const {port, material} of choices) {
        const token = {id: 'ball', material};
        const result = node.semantic().run({[port]: [token]});
        const exit = Object.keys(result.outputs).find(key => result.outputs[key].includes(token));
        assert.ok(exit);
        actions.send(port, inputTypes[port].length > 1 ? material : undefined);
        assert.deepEqual(actions.choices(), []);
        assert.throws(() => actions.send(port, material), /Not ready/);
        const event = settle(rig);
        assert.equal(event.status, 'pass');
        assert.equal(event.exit, exit);
        assert.equal(event.material, material);
        assert.equal(event.inlet, port);
        assert.deepEqual(actions.choices(), choices);
      }
      assert.equal(rig.snapshot().marbles.length, 1);
      assert.equal(rig.history.length, choices.length);
    } finally { rig.dispose(); }
    assert.deepEqual(node.admissions(rig).choices(), []);
  }
});

test('a failed measurement cannot report an ideal exit or admit another call', async () => {
  const part = straightTrack();
  const node = new Component({...part, fixture: {...part.fixture, timeout: .01}});
  const rig = await node.physics();
  try {
    const actions = node.admissions(rig);
    actions.send('in', 'C');
    const event = settle(rig);
    assert.equal(event.status, 'fail');
    assert.equal(event.reason, 'timeout');
    assert.equal(event.exit, null);
    assert.deepEqual(actions.choices(), []);
  } finally { rig.dispose(); }
});

test('a world without a fixture still permits manual experiments and fabricates no release point', async () => {
  const node = new Component({...straightTrack(), fixture: null});
  const rig = await node.physics();
  try {
    const actions = node.admissions(rig);
    assert.deepEqual(actions.choices(), []);
    assert.throws(() => actions.send('in'), /Not ready/);
    rig.addMarble({id: 'test', position: [0, 1, 0]});
    rig.step();
    assert.ok(rig.snapshot('test').time > 0);
  } finally { rig.dispose(); }
});

test('a named release must satisfy all ports along the path, including internal outlets', async () => {
  const part = straightTrack();
  const onlyC = {out: ['C']};
  const incompatible = new Component({...part, inputTypes: {in: ['B']}, outputTypes: onlyC});
  const rig = await incompatible.physics();
  try {
    assert.deepEqual(incompatible.admissions(rig).choices(), []);
    assert.throws(() => rig.drop('B', 'in'), /Not ready/);
    assert.equal(rig.snapshot().marbles.length, 0);
  } finally { rig.dispose(); }

  const narrow = new Component({...part, outputTypes: onlyC});
  const decorated = new Circuit([part.instantiate('first')]).contract({
    single: true, enrich: () => ({outputTypes: onlyC}),
  });
  for (const first of [narrow.instantiate('first'), decorated]) {
    const pair = series('pair', first, part.instantiate('last', {position: [.3, 0, 0]}));
    const world = await pair.physics();
    try {
      const actions = pair.admissions(world);
      assert.deepEqual(actions.choices(), [{port: 'first/in', material: 'C'}]);
      assert.throws(() => actions.send('first/in', 'B'), /Not ready/);
      actions.send('first/in');
      assert.equal(settle(world).exit, 'last/out');
    } finally { world.dispose(); }
  }
});

test('disposing a populated world closes every operation that touches the physics engine', async () => {
  const rig = await straightTrack().physics();
  try {
    rig.drop('B', 'in');
    assert.equal(settle(rig).status, 'pass');
  } finally { rig.dispose(); }
  rig.dispose();
  assert.equal(rig.status, 'closed');
  assert.throws(() => rig.step(), /closed/);
  assert.throws(() => rig.snapshot(), /closed/);
  assert.throws(() => rig.snapshot('marble'), /closed/);
  assert.throws(() => rig.mechanismSnapshot(), /closed/);
  assert.throws(() => rig.releaseMarble('marble', [0, 0, 0]), /closed/);
  assert.throws(() => rig.addMarble({id: 'extra', position: [0, 0, 0]}), /closed/);
});

test('an outlet measures width in its local frame', () => {
  const part = straightTrack();
  const ports = Object.fromEntries(Object.entries(part.ports).map(([key, frame]) =>
    [key, {...frame, up: [0, 0, 1]}]));
  const tilted = new Component({...part, ports}).instantiate('tilted');
  const circuit = new Circuit([tilted]);
  const cross = y => pathFixture(circuit, [tilted]).observe(
    {position: [.29, y, .011], time: 0}, {position: [.31, y, .011], time: .01});
  assert.equal(cross(0).status, 'exited');
  assert.equal(cross(.3).status, 'escaped');
});

test('the escape threshold follows the lowest placement at every scale', () => {
  for (const [height, scale] of [[0, 1], [-1, 2], [1, .5]]) {
    const part = straightTrack().instantiate('level', {position: [0, height, 0]});
    const circuit = new Circuit([part], {scale});
    const fixture = pathFixture(circuit, [part]);
    const at = drop => ({position: [0, (height - drop) * scale, 0], time: .01});
    assert.equal(fixture.observe(at(0), at(.25)), null);
    assert.equal(fixture.observe(at(.25), at(.251)).status, 'escaped');
  }
});

test('a descending guide may finish below the escape threshold of its inlet', async () => {
  const rig = await ramp({length: .65, drop: .3}).physics();
  try {
    rig.drop('C', 'in');
    assert.equal(settle(rig).exit, 'out');
  } finally { rig.dispose(); }
});
