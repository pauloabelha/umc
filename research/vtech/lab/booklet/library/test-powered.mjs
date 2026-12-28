import {createRoomSemantics} from '../shared-physics/semantic.mjs';
import assert from 'node:assert/strict';
import {installRoom} from '../room-installation.mjs';
import {roomSections} from '../room-sections.mjs';
import {poweredRoom} from './powered.mjs';
const layout = process.argv[2] ?? 'reference';

const flatten = (node) => [node, ...node.children.flatMap(flatten)];
const covered = new Map();
const requests = new Set();
function run(node, state, port, token, cut) {
  const visits = [],
    exit = [],
    paths = [];
  for (let round = 0; round < 256; round++) {
    const next = node.step(round ? {} : {[port]: [token]}, state, {cut});
    state = next.state;
    visits.push(...next.events);
    paths.push(...next.paths);
    for (const [name, tokens] of Object.entries(next.outputs))
      for (const t of tokens) exit.push({name, t, round});
    if (next.ready) return {visits, paths, exit, state, round};
  }
  throw Error('Room failed to settle');
}
const trials = [];
let wires;
for (const bit of [0, 1]) {
  const rig = await installRoom(bit, layout);
  try {
    const {routes} = rig;
    assert.throws(() => poweredRoom(bit, routes.slice(1)), /Missing returns/);
    assert.throws(() => poweredRoom(bit, [...routes, routes[0]]), /repeated return/);
    const sectionInput = routes.map(({port, exp}) => ({port, parts: exp.parts}));
    const sections = roomSections(rig.board, sectionInput);
    assert.equal(sections.byName.size, 7);
    assert.throws(
      () => roomSections(rig.board, [...sectionInput, sectionInput[0]]),
      /Invalid room section/,
    );
    const node = poweredRoom(bit, routes);
    const tree = flatten(node),
      leaves = tree.filter((n) => !n.children.length);
    const installed = [...rig.board.children, ...rig.returnExp.parts].map((p) => p.id);
    assert.deepEqual([...sections.index.keys()].sort(), installed.sort());
    assert.equal(
      leaves.filter((l) => l.kind === 'FerryElevator').length,
      layout === 'compact' ? 19 : 58,
    );
    if (layout === 'compact')
      assert.equal(leaves.filter((l) => l.source.endsWith('compact-room/trim.mjs')).length, 4);
    assert.deepEqual(leaves.map((n) => n.id).sort(), installed.sort());
    assert.throws(
      () => createRoomSemantics({...rig, returnExp: {parts: rig.returnExp.parts.slice(1)}}, bit),
      /Missing installed component/,
    );
    const view = createRoomSemantics(rig, bit);
    assert(!view.canDrop('C', 'L'));
    assert.throws(() => view.drop('C', 'S'), /not ready/);
    view.drop('B', 'helper');
    assert.deepEqual(view.snapshot().activeIds, ['merge3/right']);
    while (view.status === 'running') view.step();
    assert.equal(view.status, 'waiting');
    assert.deepEqual(
      view.events.map((e) => e.leaf),
      ['merge3/right', 'merge3/bowl', 'B/tray'],
    );
    assert(!view.canDrop('B', 'helper'));
    wires = tree.flatMap((n) => n.wires);
    assert.equal(new Set(wires.map((w) => w.id)).size, wires.length);
    let state = node.initialState(),
      pose = bit;
    const helper = state.children.B.children['B/tray'].held[0];
    for (const [i, port] of [...'LLSSLS'].entries()) {
      const token = {id: 'c' + i, material: 'C'};
      const r = run(node, state, port, token);
      requests.add(pose + port);
      pose = 1 - pose;
      // A new reference state is only the comparison oracle. Continue
      // below with the actual state and the identical resident marble.
      assert.deepEqual(r.state, poweredRoom(pose, routes).initialState());
      assert.equal(r.exit.length, 1);
      assert.equal(r.exit[0].name, port === 'S' ? String(pose) : 'Lexit');
      assert.equal(r.exit[0].t, token);
      assert.equal(r.state.children.D.value, pose);
      assert.equal(r.state.children.H.value, 1);
      assert.equal(r.state.children.C.value, 1);
      assert.equal(r.state.children.B.children['B/tray'].held[0], helper);
      assert.equal(r.visits.find((e) => e.id === 'D').token, port === 'S' ? token : helper);
      const seen = r.visits.filter((e) => e.id.includes('-lift'));
      if (port === 'L') {
        assert(r.exit[0].round < r.round);
        for (const {port: from, exp} of routes) {
          const expected = from === 'S' + (1 - pose) + '.helper' ? [] : exp.parts.map((p) => p.id);
          const actual = r.visits.filter((e) => exp.parts.some((p) => p.id === e.id));
          assert.deepEqual(
            actual.map((e) => e.id),
            expected,
          );
          assert(actual.every((e) => e.token === (from === 'C.return' ? token : helper)));
        }
      } else assert.equal(seen.length, 0);
      view.drop('C', port);
      assert(!view.canDrop('C', port));
      for (let i = 0; i <= r.round; i++) {
        view.step();
        const snapshot = view.snapshot();
        assert(snapshot.balls.every((b) => installed.includes(b.at)));
        assert(snapshot.activeIds.every((id) => installed.includes(id)));
      }
      assert.equal(view.status, 'pass');
      assert.equal(view.history.at(-1).exit, r.exit[0].name);
      assert.equal(view.history.at(-1).elapsed, r.round + 1);
      assert.equal(view.snapshot().word, pose);
      assert.deepEqual(view.snapshot().balls, [{...helper, at: 'B/tray'}]);
      assert.equal(view.waiting, 'B');
      assert.equal(rig.tick, 0);
      assert.equal(rig.status, 'ready');
      trials.push({
        bit,
        port,
        pose,
        exit: r.exit[0].name,
        exitRound: r.exit[0].round,
        settledRound: r.round,
        wheels: seen.length,
      });
      for (const link of r.paths) covered.set(link.id, {node, state, port, token});
      state = r.state;
    }
  } finally {
    rig.dispose();
  }
}
assert.deepEqual(requests, new Set(['0S', '0L', '1S', '1L']));
for (const {id} of wires) {
  const {node, state, port, token} = covered.get(id);
  assert.throws(() => run(node, state, port, token, id), /Disconnected output/);
}
console.log(JSON.stringify({trials, cuts: wires.length}));
