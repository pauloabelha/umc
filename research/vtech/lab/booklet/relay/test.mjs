import assert from 'node:assert/strict';
import {crossSL} from '../../../papers/umc-course/engine/sl-network.mjs';
import {VTechBuilder} from '../library/physical-plan.mjs';
import {makeRelay} from './model.mjs';
import {roomSession} from './semantic.mjs';
import {relayEdges} from './wiring.mjs';

// The engine stores the next arm, the complement of the visible rocker pose.
const trace = process.argv.includes('--trace');
const exits = ['0', '1', 'Lexit'];
function ideal(start) {
  const bits = [1 - start];
  return (inlet) => {
    const event = crossSL(exits, bits, inlet === 'S' ? 0 : 1);
    return {pose: 1 - event.bit, exit: event.next};
  };
}

function follow(room, inlet) {
  const paths = [];
  let result, firstExit;
  for (let i = 0; i < 32; i++) {
    result = room.step(i ? undefined : inlet);
    paths.push(...result.paths);
    if (result.exit) firstExit ??= i + 1;
    if (result.ready) return {...result, paths, firstExit, contacts: i + 1};
  }
  assert.fail('No ready boundary');
}

const kit = [makeRelay(0), makeRelay(1)];
const sources = new Set(kit[0].wires.map((wire) => wire.from));
const merges = new Set(kit[0].children.filter((n) => n.kind === 'Merge').map((n) => n.id));
const edges = new Map(relayEdges);
assert.equal(edges.size, relayEdges.length);
const orders = new Set();
let requests = 0;
for (const priority of ['B', 'C'])
  for (const start of [0, 1])
    for (let word = 0; word < 64; word++) {
      const room = roomSession(start, {priority});
      const session = new VTechBuilder(kit[start]).semantic();
      const helper = session.state.children.B1.children['B1/tray'].held[0];
      const cross = ideal(start);
      for (let i = 0; i < 6; i++) {
        const inlet = (word >> i) & 1 ? 'L' : 'S';
        const before = room.snapshot().pose;
        const {pose, exit} = cross(inlet);
        const umc = follow(room, inlet);
        assert.equal(umc.pose, pose);
        assert.equal(umc.exit, exit);
        assert.equal(umc.marbles.B, 'B1');
        const control = {id: 'request-' + i, material: 'C'};
        const v = session.run({[inlet]: [control]});
        assert(v.ready);
        assert.equal(umc.contacts, inlet === 'S' ? 2 : 8);
        assert.equal(v.rounds, inlet === 'S' ? 5 : before === 0 ? 20 : 22);
        assert.deepEqual(v.state, kit[pose].initialState());
        assert.equal(v.state.children.B1.children['B1/tray'].held[0], helper);
        assert.deepEqual(Object.values(v.outputs).flat(), [control]);
        assert.equal(v.outputs[exit][0], control);
        const flips = v.events.filter((e) => e.id === 'D');
        assert.equal(flips.length, 1);
        assert.equal(flips[0].token, inlet === 'S' ? control : helper);

        // Interleavings may differ. Contract the kit's internal ramps and joins
        // and compare the ordered active outlets along each marble's path.
        const actual = {B: [], C: []};
        for (const {from, token} of v.paths) {
          assert.equal(token, token.material === 'B' ? helper : control);
          const [id, port] = from.split('.');
          if (sources.has(from) && !merges.has(id))
            actual[token.material].push(id === kit[start].id ? port + '.out' : from);
        }
        const observed = {B: [], C: []};
        for (const {from, to, token} of umc.paths) {
          assert.equal(edges.get(from), to);
          if (token.material === 'B') assert.equal(token.id, helper.id);
          observed[token.material].push(from);
        }
        assert.deepEqual(observed, actual);
        if (inlet === 'L') orders.add(umc.paths.find((p) => p.to === 'B2.in').token.material);
        if (trace)
          console.log(
            JSON.stringify({
              priority,
              start,
              word,
              i,
              inlet,
              before,
              umc,
              kit: {
                rounds: v.rounds,
                pose: v.state.children.D.value,
                ready: v.ready,
                outputs: v.outputs,
                paths: v.paths,
              },
            }),
          );
        requests++;
      }
    }
assert.deepEqual(orders, new Set(['B', 'C']));

// Exhaust the priorities at every active contact, including steps with
// only one enabled marble. Distinct priority words may induce the same run.
let schedules = 0;
for (const single of [false, true]) {
  const cost = single ? 12 : 8;
  const home = single ? 'B' : 'B1';
  for (const start of [0, 1]) {
    const helperContactsLeft = new Set();
    for (let mask = 0; mask < 2 ** cost; mask++) {
      const room = roomSession(start, {single});
      let firstExit;
      let flips = 0;
      for (let tick = 0; tick < cost; tick++) {
        const result = room.step(tick ? undefined : 'L', (mask >> tick) & 1 ? 'B' : 'C');
        if (result.contact === 'D') flips++;
        if (result.exit) {
          firstExit ??= tick + 1;
          assert.equal(result.exit, 'Lexit');
          assert.equal(flips, 1);
          assert.equal(result.pose, 1 - start);
        }
        assert.equal(result.ready, tick === cost - 1);
      }
      const final = room.snapshot();
      assert.equal(final.exit, 'Lexit');
      assert.equal(final.marbles.B, home);
      assert.deepEqual(final.bits, roomSession(1 - start, {single}).snapshot().bits);
      helperContactsLeft.add(cost - firstExit);
      schedules++;
    }
    assert.deepEqual(helperContactsLeft, new Set(single ? [0, 1, 2] : [0, 1]));

    // Admit immediately at the first exit, even if B is still on the return.
    // A new Blind must wait for that very same helper. A Branch can pass it.
    const room = roomSession(start, {single, priority: 'C'});
    const cross = ideal(start);
    let helper;
    for (const inlet of 'LLSSLSL') {
      const {pose, exit} = cross(inlet);
      let result = room.step(inlet);
      assert.throws(() => room.step(inlet), /in flight/);
      for (let tick = 0; !result.exit; tick++) {
        assert(tick < cost + 2);
        for (const {token} of result.paths)
          if (token.material === 'B') {
            helper ??= token;
            assert.equal(token, helper);
          }
        result = room.step();
      }
      assert.equal(result.exit, exit);
      assert.equal(result.pose, pose);
      if (inlet === 'L') assert.equal(result.ready, false);
    }
    const settled = follow(room);
    assert.equal(settled.marbles.B, home);
    assert.equal(settled.requests, 7);
  }
}

// Each cut must break an execution that normally uses that connection.
// Include every socket of every nested device, even the final helper return.
function allWires(node) {
  return [...node.wires, ...node.children.flatMap(allWires)];
}
const cuts = new Map();
for (const component of kit)
  for (const inlet of ['S', 'L']) {
    const input = {[inlet]: [{id: 'probe', material: 'C'}]};
    for (const {from} of component.session().run(input).paths)
      if (!cuts.has(from)) cuts.set(from, () => component.session().run(input, {cut: from}));
  }
assert.equal(cuts.size, allWires(kit[0]).length);
for (const {from} of allWires(kit[0])) assert.throws(cuts.get(from), /Disconnected/);
for (const [cut] of relayEdges) {
  let witnessed = false;
  for (const start of [0, 1])
    for (const inlet of ['S', 'L'])
      if (follow(roomSession(start), inlet).paths.some((p) => p.from === cut)) {
        assert.throws(() => follow(roomSession(start, {cut}), inlet), /Disconnected/);
        witnessed = true;
      }
  assert(witnessed, cut);
}
console.error({requests, schedules, umcCuts: relayEdges.length, kitCuts: cuts.size});
