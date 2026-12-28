import assert from 'node:assert/strict';
import {pathToFileURL} from 'node:url';
import {roomNode} from '../library/room.mjs';
import {createRoomSemantics} from '../shared-physics/semantic.mjs';
import {
  jointCore,
  jointRoom,
  jointTopology,
  jointCrossings,
  pairedTopology,
  pairedCrossings,
  swappedTopology,
  swappedCrossings,
  regroup,
} from './contract.mjs';

const shared = 'direct-shared';
const roomPorts = new Set(jointTopology.routes.map((e) => e.from));
const resident = (state) => state.children.B.children['B/tray'].held[0];
const wiresOf = (node) => [...node.wires, ...node.children.flatMap(wiresOf)];
const project = (paths, material) =>
  paths.filter((p) => p.token.material === material && roomPorts.has(p.from)).map((p) => p.from);
function inventory(state) {
  if (state.held) return state.held;
  return [...Object.values(state.pending).flat(), ...Object.values(state.children).flatMap(inventory)];
}

// A witness for every combination of retained pose and request, with no
// resets between calls. The opposite pose's ready state closes the induction.
function exercise(bit, make, topology, view, routes = []) {
  const node = make(bit);
  const session = node.session();
  const reference = roomNode(shared, bit).session();
  const helper = resident(session.state);
  const seen = new Map();
  const trials = [];
  const paired = topology !== jointTopology;
  const swapped = topology === swappedTopology;
  const crossings = swapped ? swappedCrossings : paired ? pairedCrossings : jointCrossings;
  const banks = new Map(routes.map(({port, exp}) => [port, exp.parts.map((p) => p.id)]));
  const transport = new Set([...banks.values()].flat());
  for (const [i, port] of [...'LLSSLS'].entries()) {
    const before = session.state;
    const ctrl = {id: 'request-' + i, material: 'C'};
    const input = {[port]: [ctrl]};
    const original = reference.run(input);
    assert(original.ready);
    const events = [],
      paths = [],
      exits = [];
    let round = 0;
    do {
      const step = session.step(round ? {} : input);
      round++;
      assert(round < 512);
      events.push(...step.events);
      paths.push(...step.paths);
      for (const [name, bag] of Object.entries(step.outputs))
        for (const t of bag) exits.push({name, t, round});
      const tokens = inventory(step.state).concat(exits.map((e) => e.t));
      assert.equal(tokens.length, 2);
      assert(tokens.includes(helper) && tokens.includes(ctrl));
      if (step.ready) break;
    } while (true);

    const pose = reference.state.children.D.value;
    assert.deepEqual(session.state, make(pose).initialState());
    assert.equal(resident(session.state), helper);
    assert.equal(exits.length, 1);
    const [{name: exit, t, round: exitRound}] = exits;
    assert.equal(t, ctrl);
    assert.deepEqual(original.outputs[exit], [ctrl]);
    // Compare per marble. Merge reassociation can change the order in which
    // the pair arrives at the barrel, never either marble's checkpoints.
    const traces = {};
    for (const material of ['B', 'C']) {
      const canonical = project(original.paths, material).filter((p) => !p.startsWith('merge'));
      if (material === 'C') canonical.unshift(port + '.out');
      traces[material] = project(paths, material);
      assert.equal(traces[material].join(' '), crossings(...canonical));
      const visits = events
        .filter((e) => e.token.material === material && transport.has(e.id))
        .map((e) => e.id);
      assert.deepEqual(
        visits,
        traces[material].flatMap((from) => banks.get(from) ?? []),
      );
    }
    const join = events.filter((e) => e.id === 'merge1');
    assert.equal(join.length, +(port === 'L'));
    if (port === 'L') {
      assert.equal(join[0].token, helper);
      const pair = events.filter((e) => e.id === 'B/tray' && e.output === 'out');
      assert.equal(pair.length, 2);
      assert(pair.every((e) => e.emitted.includes(ctrl) && e.emitted.includes(helper)));
      if (paired) {
        const [outbound, returning, ...extra] = events.filter((e) => e.id === 'merge0');
        assert(!extra.length && outbound.token === ctrl && returning.token === helper);
        assert(events.indexOf(outbound) < events.indexOf(pair[1]));
        assert(events.indexOf(pair[1]) < events.indexOf(returning));
      }
    }
    if (view) {
      view.drop('C', port);
      for (let j = 0; j < round; j++) {
        assert(!view.canDrop('C', 'L') && !view.canDrop('C', 'S'));
        view.step();
      }
      assert.equal(view.status, 'pass');
      assert.equal(view.history.at(-1).exit, exit);
      assert.equal(view.snapshot().word, pose);
      assert.deepEqual(view.snapshot().balls, [{...helper, at: 'B/tray'}]);
    }
    for (const {id} of paths) seen.set(id, {before, input});
    trials.push({from: before.children.D.value, port, exit, pose, exitRound, readyRound: round, traces});
  }
  assert.equal(new Set(trials.map((r) => r.from + r.port)).size, 4);
  const wires = wiresOf(node);
  assert.equal(seen.size, wires.length);
  for (const {id} of wires) {
    const {before, input} = seen.get(id);
    assert.throws(() => node.session(before).run(input, {cut: id}), /Disconnected output/);
  }
  return {bit, paired, swapped, trials, cuts: wires.length};
}

export function testInstalled(bit, rig) {
  const {routes, topology} = rig;
  assert([jointTopology, pairedTopology, swappedTopology].includes(topology));
  const make = (pose) => jointRoom(pose, routes, topology);
  const view = createRoomSemantics(rig, bit, make(bit));
  const initial = rig.tick;
  assert(!view.canDrop('C', 'L'));
  view.drop('B', 'helper');
  for (let i = 0; i < 4 && view.status === 'running'; i++) view.step();
  assert.equal(view.status, 'waiting');
  assert.deepEqual(
    view.events.map((e) => e.leaf),
    ['merge3/right', 'merge3/bowl', 'B/tray'],
  );
  assert(!view.canDrop('B', 'helper'));
  const result = exercise(bit, make, topology, view, routes);
  const drives = rig.returnExp.bodies.filter((b) => b.drive).map((b) => b.id);
  const elevators = routes
    .flatMap(({exp}) => exp.circuit.instances)
    .filter((p) => p.component.name === 'FerryElevator')
    .map((p) => p.id);
  assert.deepEqual(drives.sort(), elevators.map((id) => id + '/rotor').sort());
  assert.equal(rig.tick, initial);
  return {...result, elevators};
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  assert.throws(() => regroup({'S0.helper': 'merge1.left'}), /repeated input/);
  assert.throws(() => regroup({'D.left': 'S1.in', 'D.right': 'S0.in'}), /Changed destination/);
  const {createJointRoom} = await import('./bank.mjs');
  for (const t of [jointTopology, pairedTopology, swappedTopology])
    for (const bit of [0, 1]) {
      const core = exercise(bit, (pose) => jointCore(pose, t), t);
      const rig = await createJointRoom({bit, paired: core.paired, swapped: core.swapped});
      try {
        assert.equal(rig.topology, t);
        const installed = testInstalled(bit, rig);
        assert.deepEqual(
          installed.trials.map((r) => r.traces),
          core.trials.map((r) => r.traces),
        );
        console.log(JSON.stringify({coreCuts: core.cuts, ...installed}));
      } finally {
        rig.dispose();
      }
    }
}
