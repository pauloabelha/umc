import {compareTrace} from './comparison.mjs';
import {initPhysics, DT} from '../../m56/physics.mjs';
import {createWorld, admit, advance} from '../shared-physics/components.mjs';
import {xyz} from '../shared-physics/sorter.mjs';
import {mountRoute} from '../returns/lift.mjs';
import {boardComponent, bindBoard} from './contract.mjs';
import {placeRoom} from './placement.mjs';
import {linksFor} from './links.mjs';
import {createBoardSemantics} from './semantic.mjs';

const hz = 1 / DT;
// The mechanical clock is continuous across requests. Both residents
// enter through the public preparation mouths and remain until disposal.
export async function buildBoard(word, options = {}) {
  if (options.semantic && options.cut) throw Error('A physical cut cannot modify the semantic board');
  const rig = await boardComponent(word).physics(options);
  if (!options.semantic) return rig;
  try {
    return createBoardSemantics(rig);
  } catch (error) {
    rig.dispose();
    throw error;
  }
}
export async function installBoard(component, options = {}) {
  await initPhysics();
  const world = createWorld();
  try {
    const rooms = [];
    const settings = {
      throat: options.throat,
      barrel: options.barrel,
      cut: options.cut,
      delay: options.delay,
    };
    const nodes = component.children.filter((n) => n.probe?.digits);
    for (const [i, node] of nodes.entries()) {
      const bit = node.initialState().children[node.probe.digits[0][0]].value;
      rooms.push(await placeRoom(world, node.id, bit, [i * (options.spacing ?? 1.45), 0, 0], settings));
    }
    const {links, join} = linksFor(component, rooms, options);
    const node = bindBoard(component, {rooms, links, join});
    const motors = links.map(({exp}) => mountRoute(world, exp, settings));
    const monitor = machine(world, node, rooms, links, motors);
    options.onInstall?.(world, monitor);
    return monitor;
  } catch (error) {
    world.free();
    throw error;
  }
}
// The current physical stations emit scoped part IDs, not occurrence paths.
// Check that narrower contract across the entire installed tree, not just
// the exposed terminals: an internal crossing must never masquerade as one.
export function scopedTerminalPorts(component) {
  const ids = new Set();
  function visit(node) {
    if (ids.has(node.id)) throw Error('Physical observer requires globally scoped IDs: ' + node.id);
    ids.add(node.id);
    node.children.forEach(visit);
  }
  component.children.forEach(visit);
  return new Map(component.boundaryAliases()
    .filter(({path}) => path.length > 1)
    .map(({node, port, external}) => [node.id + '.' + port, external]));
}
export function machine(world, component, rooms, links, motors, {admissions, compare = compareTrace, timeout = 300} = {}) {
  const sorters = rooms.flatMap((r) => r.station.sorters);
  const [input] = component.inputs;
  const first = component.wires.find((w) => w.from === component.id + '.' + input).to.split('.');
  const terminals = scopedTerminalPorts(component);
  const events = [],
    history = [],
    balls = [];
  let status = 'ready',
    tick = 0,
    started = 0,
    old,
    inlet,
    exit,
    exitTick,
    sequence = 0;
  const read = () => rooms.reduce((word, r, i) => word + r.station.d.word() * 2 ** i, 0);
  const ready = () => rooms.every((r) => r.station.isSettled());
  const held = (room, i) => room.station.b.held(room.localCells(balls[i].position));
  function canDrop(material, port) {
    return status === 'ready'
      ? material === 'B' && port === 'helper'
      : ['waiting', 'pass'].includes(status) && material === component.probe.request && (admissions ? Object.hasOwn(admissions,port) : port === input);
  }
  function drop(material, port, offset = 0) {
    if (!canDrop(material, port)) throw Error('Not ready for ' + material + ' at ' + port);
    const helper = material === 'B';
    const entries = helper ? rooms.map(room => room.release('helper', offset)) : admissions ? [admissions[port](offset)] : [rooms.find(r=>r.id===first[0]).release(first[1],offset)];
    for (const [i,{position, velocity}] of entries.entries()) {
      balls.push({
        ...admit(world, material, position, velocity),
        position,
        id: helper ? 'helper@' + rooms[i].id : 'control@' + ++sequence,
        last: tick,
      });
    }
    old = read();
    started = tick;
    events.length = 0;
    inlet = port;
    status = 'running';
    exit = null;
    exitTick = null;
  }
  // Apertures are passive. A guide can only report a forward crossing
  // through its outlet section. No marble is re-issued on a seam.
  const planes = links.flatMap(({exp}) =>
    exp.parts.map(({id}) => {
      const {normal, position: p} = exp.circuit.port(id, 'out');
      const axis = Math.abs(normal[0]) > 0.5 ? 0 : 2;
      return {port: id + '.out', axis, p, sign: Math.sign(normal[axis])};
    }),
  );
  function observe(ball) {
    const before = ball.position,
      body = ball.body,
      after = xyz(body),
      velocity = body.linvel();
    ball.position = after;
    const record = (port) => {
      const event = {
        id: ball.id,
        material: ball.material,
        port,
        tick,
        position: after,
        velocity: Object.values(velocity),
        spin: Object.values(body.angvel()),
      };
      events.push(event);
      ball.last = tick;
      if (terminals.has(port)) {
        exit = terminals.get(port);
        exitTick = tick;
        ball.terminal = exit;
      }
    };
    for (const r of rooms) {
      if (Math.abs(after[0] - r.offset[0]) > 0.72) continue;
      r.station.sample(
        r.localCells(before),
        r.localCells(after),
        velocity,
        tick,
        (p) => p && record(r.id + '/' + p),
      );
    }
    for (const {port, axis, p, sign} of planes) {
      if (
        (before[axis] - p[axis]) * sign < 0 &&
        (after[axis] - p[axis]) * sign >= 0 &&
        Math.abs(after[2 - axis] - p[2 - axis]) < 0.032 &&
        Math.abs(after[1] - p[1]) < 0.045
      )
        record(port);
    }
    if (ball.terminal) {
      world.removeRigidBody(body);
      ball.body = null;
    }
  }
  function step() {
    if (status !== 'running') return;
    tick++;
    const time = tick / hz;
    for (const r of rooms) r.station.transport.advance(time);
    for (const m of motors) m.advance(time);
    advance(world, balls, sorters);
    for (const ball of balls) if (ball.body) observe(ball);
    const preload = inlet === 'helper',
      elapsed = tick - started;
    const escaped = balls.some((b) => b.body && b.position[1] < -0.75);
    const helperOut = balls.some((b) => b.material === 'B' && b.terminal);
    const dwell = rooms.every((r, i) => tick - balls[i].last >= 1.5 * hz);
    const stalled = tick - (events.at(-1)?.tick ?? started) > 50 * hz;
    if (
      !stalled &&
      !escaped &&
      !helperOut &&
      elapsed < (preload ? 1.5 * hz : timeout * hz) &&
      !(exit && dwell && rooms.every(held) && ready())
    )
      return;
    const phase = rooms.map((r) => r.station.phases.words()),
      word = read(),
      settled = ready(),
      resident = rooms.every(held);
    const cause = stalled
      ? 'no crossing for 50 s'
      : escaped
        ? 'escaped'
        : helperOut
          ? 'helper exited'
          : !resident
            ? 'helper absent'
            : !settled
              ? 'mechanism moving'
              : phase.some((p) => p.C !== 1 || p.H !== 1)
                ? 'phase not restored'
                : !preload && !exit
                  ? 'no exit'
                  : null;
    status = cause ? 'fail' : preload ? 'waiting' : 'pass';
    history.push({
      status,
      old,
      word,
      phase,
      held: resident,
      settled,
      events: [...events],
      tick,
      elapsed,
      exit,
      exitTick,
      cause,
      inlet,
      balls: balls.map(({id, material, terminal, position}) => ({id, material, terminal, position})),
    });
    const row = history.at(-1);
    // Read the independent semantic postcondition only after the mechanical
    // measurement. A bad trace can stop admission but never write the word.
    const check = compare(old, row, component);
    if (!check.ok) {
      row.errors = check.errors;
      row.cause ??= 'trace mismatch';
      row.status = status = 'fail';
    }
    if (status === 'pass') balls.pop();
  }
  function snapshot() {
    return {
      word: read(),
      rooms: rooms.map((r) => r.snapshot()),
      balls: balls.filter((b) => b.body).map(({id, material, position}) => ({id, material, position})),
      mechanisms: motors.flatMap((m) =>
        m.drives.map(({id, body}) => ({
          id,
          position: xyz(body),
          rotation: Object.values(body.rotation()),
        })),
      ),
    };
  }
  return {
    rooms,
    links,
    component,
    canDrop,
    drop,
    step,
    history,
    events,
    snapshot,
    get tick() {
      return tick;
    },
    get status() {
      return status;
    },
    dispose: () => world.free(),
  };
}
