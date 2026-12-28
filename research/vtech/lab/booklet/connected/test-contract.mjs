import assert from 'node:assert/strict';
import {VTechBuilder} from '../library/physical-plan.mjs';
import {buildBoard} from './board.mjs';
import {boardComponent, boardCore, bindBoard, checkInventory} from './contract.mjs';

const flatten = (n) => [n, ...n.children.flatMap(flatten)];
const wires = (n) => flatten(n).flatMap((c) => c.wires);
const outputs = (paths, id, accept) =>
  paths.filter((p) => p.token.id === id && accept(p.from)).map((p) => p.from);
const residents = (state) =>
  ['R0', 'R1'].map((id) => state.children[id].children[id + '/B'].children[id + '/B/tray'].held[0]);
const write = (row) => console.log(JSON.stringify(row));

function rejectTampering(word, rig) {
  const source = boardComponent(word);
  const {rooms, links} = rig,
    join = links.find((l) => !l.from);
  const transport = links.filter((l) => l.from);
  const bind = (change) => bindBoard(source, {rooms, links, join, ...change});
  for (const link of transport) {
    assert.throws(() => bind({links: links.filter((l) => l !== link)}), /Missing or misdirected/);
    assert.throws(
      () => bind({links: links.map((l) => (l === link ? {...l, to: link.from} : l))}),
      /Missing or misdirected/,
    );
    const other = transport.find((l) => l !== link);
    assert.throws(
      () => bind({links: links.map((l) => (l === link ? {...l, exp: other.exp} : l))}),
      /Detached transport/,
    );
  }
  const [a, b] = rooms;
  assert.throws(() => bind({rooms: [b, a]}), /Changed room order/);
  assert.throws(() => bind({rooms: [{...a, bit: 1 - a.bit}, b]}), /Changed initial state/);
  assert.throws(
    () => bind({rooms: [{...a, board: {...a.board, edges: a.board.edges.slice(1)}}, b]}),
    /Changed room connection/,
  );
  assert.throws(() => checkInventory({...rig, links: links.slice(1)}), /Missing installed part/);
}

function advance(view, material, inlet, check) {
  assert(view.canDrop(material, inlet));
  const start = view.tick;
  view.drop(material, inlet);
  assert.throws(() => view.drop(material, inlet), /Not ready/);
  while (view.status === 'running') {
    assert(!view.canDrop('B', 'helper') && !view.canDrop('C', 'in'));
    assert(view.tick - start < 512);
    view.step();
    check(view.snapshot());
  }
  const row = view.history.at(-1);
  assert(row.held && row.settled);
  assert.deepEqual(row.phase, [
    {C: 1, H: 1},
    {C: 1, H: 1},
  ]);
  assert.equal(row.elapsed, view.tick - start);
  assert.equal(row.cause, null);
  assert.equal(row.balls.length, 2);
  for (const {id, material, at} of row.balls) {
    assert.equal(material, 'B');
    assert.equal(at, id.slice('helper@'.length) + '/B/tray');
  }
  return row;
}

const witnessed = new Map();
let installation;
for (let start = 0; start < 4; start++) {
  let physics;
  const view = await buildBoard(start, {
    semantic: true,
    onInstall: (_, monitor) => {
      physics = monitor;
    },
  });
  try {
    const {component} = view;
    const stock = new Set(
      flatten(component)
        .filter((n) => !n.children.length)
        .map((n) => n.id),
    );
    assert.equal(view.status, 'ready');
    assert.equal(view.snapshot().word, start);
    assert.equal(view.snapshot().balls.length, 0);
    assert.throws(() => view.drop('C', 'in'), /Not ready/);
    const before = physics.snapshot();
    if (!start) {
      installation = component;
      rejectTampering(start, view);
      const ids = wires(component).map((w) => w.id);
      assert.equal(new Set(ids).size, ids.length);
    }
    const check = (frame) => {
      assert.equal(frame.balls.length, new Set(frame.balls.map((b) => b.id)).size);
      for (const {at} of frame.balls) assert(stock.has(at));
      for (const id of frame.activeIds) assert(stock.has(id));
      assert.equal(frame.word, frame.rooms[0].word + 2 * frame.rooms[1].word);
    };
    const preload = advance(view, 'B', 'helper', check);
    assert.equal(preload.status, 'waiting');
    assert.equal(preload.word, start);
    for (const id of ['R0', 'R1']) {
      assert.deepEqual(
        preload.events.filter((e) => e.id === 'helper@' + id).map((e) => e.leaf),
        ['merge3/right', 'merge3/bowl', 'B/tray'].map((leaf) => id + '/' + leaf),
      );
    }
    write({start, operation: 0, ...preload});
    const reference = boardComponent(start).session();
    const core = boardCore(start);
    const ideal = core.session(),
      installed = component.session();
    const helpers = residents(installed.state);
    const sockets = new Set(wires(core).map((w) => w.from));
    const logical = (from) =>
      !from.includes('/merge') && (!from.startsWith('join0') || from === 'join0.out');
    let old = start;
    for (let operation = 1; operation <= 8; operation++) {
      const token = {material: 'C', id: 'control@' + operation},
        input = {in: [token]};
      const prior = installed.state;
      const a = reference.run(input),
        b = ideal.run(input),
        c = installed.run(input);
      assert(a.ready && b.ready && c.ready);
      const exit = old ? 'decremented' : 'zero';
      const next = Math.max(0, old - 1);
      for (const result of [a, b, c]) {
        assert.equal(Object.values(result.outputs).flat().length, 1);
        assert.equal(result.outputs[exit][0], token);
      }
      // Each B remains in its own room. Reassociation can change interleaving
      // between different marbles, never an individual marble's route.
      for (const {id} of [...helpers, token]) {
        assert.deepEqual(outputs(a.paths, id, logical), outputs(b.paths, id, logical));
        assert.deepEqual(
          outputs(b.paths, id, () => true),
          outputs(c.paths, id, (p) => sockets.has(p)),
        );
      }
      residents(installed.state).forEach((t, i) => assert.equal(t, helpers[i]));
      for (const {id} of c.paths)
        if (!witnessed.has(id)) witnessed.set(id, {node: component, prior, input, old});
      const row = advance(view, 'C', 'in', check);
      assert.equal(row.status, 'pass');
      assert.equal(row.old, old);
      assert.equal(row.exit, exit);
      assert.equal(row.word, next);
      assert.equal(row.elapsed, c.rounds);
      assert.equal(row.exitTick < row.tick, exit === 'zero');
      assert.equal(view.snapshot().word, next);
      assert.deepEqual(
        row.events.filter((e) => e.id === token.id && e.output).map((e) => e.port),
        outputs(c.paths, token.id, (p) => stock.has(p.split('.')[0])),
      );
      write({start, operation, ...row});
      old = next;
    }
    assert.deepEqual(physics.snapshot(), before);
    assert.equal(physics.tick, 0);
  } finally {
    view.dispose();
  }
}

// S1.helper is a valid path of each Shared bit. In DECJZ a blind request
// occurs only after branching from 0 to 1, so its B always takes S0. Probe
// the complementary blind case on each installed room separately.
const registerCuts = witnessed.size;
for (const room of installation.children.filter((c) => c.probe?.digits)) {
  const prior = room.initialState(),
    input = {L: [{id: 'probe', material: 'C'}]};
  const result = room.session(prior).run(input);
  assert(result.ready && result.outputs.Lexit[0] === input.L[0]);
  for (const {id} of result.paths)
    if (!witnessed.has(id)) witnessed.set(id, {node: room, prior, input, old: 0});
}
assert.equal(witnessed.size - registerCuts, 6);
assert.equal(witnessed.size, wires(installation).length);
for (const {id, from} of wires(installation)) {
  const {node, prior, input, old} = witnessed.get(id);
  const error = 'Disconnected output ' + from;
  assert.throws(() => node.session(prior).run(input, {cut: id}), {message: error});
  write({cut: id, scope: node.id, old, error});
}

assert.throws(() => boardComponent(-1), /two-bit/);
assert.throws(() => boardComponent(4), /two-bit/);
const node = boardComponent(0);
let disposed = false;
const backend = {
  physics: (component) => ({
    component: {...component, outputs: ['wrong']},
    dispose: () => {
      disposed = true;
    },
  }),
};
await assert.rejects(new VTechBuilder(node, backend).physics(), /changed outputs/);
assert(disposed);
write({starts: 4, requests: 32, registerCuts, roomCuts: witnessed.size - registerCuts});
