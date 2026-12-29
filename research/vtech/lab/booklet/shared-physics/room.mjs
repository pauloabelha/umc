// A single gravity world. All observations are passive. S can complete
// while the resident stays in B. A partial L trial starts at merge3.left.
// Unconnected return mouths stop the trial without an invented exit.
import {initPhysics} from '../../m56/physics.mjs';
import {mergeFeed} from '../merge/feed.mjs';
import {barrelFeed} from '../m18/feed.mjs';
import {localPosition} from './sorter.mjs';
import {
  boundaryExit,
  expectedCrossings,
  admit,
  advance,
  experiment,
  radius,
  createWorld,
  buildBarrel,
  buildBranch,
  attachPhases,
} from './components.mjs';

import {installPower} from './power.mjs';
export const createPoweredRoomPhysics = (options = {}) =>
  createRoomPhysics({
    ...options,
    feed:
      options.feed ??
      barrelFeed({
        x: -0.004,
        throat: options.power?.throat ?? undefined,
        y: options.power?.neckHeight ?? 0.072,
        leftExtension: options.power?.leftExtension ?? 0.04,
        cut: options.cut?.startsWith('merge3/') ? options.cut.split('/')[1].split('.')[0] : null,
      }),
    install: (world, parts) => installPower(world, parts, {...options.power, cut: options.cut}),
  });
const template = experiment('room', ['merge3', 'B', 'X', 'C', 'H', 'merge4', 'D', 'S0', 'S1']);
export async function createRoomPhysics({
  world: sharedWorld,
  bit = 0,
  cut = null,
  fieldOff = false,
  feed,
  install,
  settings: {clearance = 0.003, seam = 0, barrel = {}} = {},
} = {}) {
  await initPhysics();
  const world = sharedWorld ?? createWorld();
  const edge = template.edges.find((e) => e.from === cut);
  const omitted = edge?.to.split('.')[0];
  const b = buildBarrel(world, barrel, omitted, fieldOff);
  const phases = attachPhases(world, b.sorters[0], {}, cut);
  const [x, y, z] = phases.records.find((c) => c.id === 'H').d.ports.left;
  const origin = [x, y - 0.1 - clearance - 0.2668, z + 0.155 + seam];
  const d = buildBranch(world, bit, {}, cut?.startsWith('D.') ? cut : omitted, fieldOff, origin);
  const m4 = mergeFeed({
    origin,
    yaw: Math.PI / 2,
    cut: cut?.startsWith('merge4/') ? cut.split('/')[1].split('.')[0] : null,
  })(world);
  const m3 = (
    feed ?? barrelFeed({cut: cut?.startsWith('merge3/') ? cut.split('/')[1].split('.')[0] : null})
  )(world, b);
  const transport = install?.(world, {b, d, phases, m3, m4});
  const sorters = [...b.sorters, ...d.sorters];
  const components = [b, phases, d, m4, m3, ...sorters, ...(transport?.stack ?? [])];
  const geometry = components.flatMap((c) => c.geometry);
  const display = Object.assign({}, ...components.map((c) => c.display));
  const transforms = Object.assign({}, ...components.map((c) => c.transforms));
  const ids = new Set(geometry.map((s) => s.id));
  const spec = transport?.stack
    ? experiment(
        'powered',
        ['merge0', 'merge1', 'merge2', 'merge3', 'B', 'X', 'C', 'H', 'merge4', 'D', 'S0', 'S1'],
        transport.topology,
        transport.topology ? transport.routes : [],
      )
    : template;
  const crossings = transport?.crossings ?? expectedCrossings;
  const board = {
    ...spec,
    children: spec.children.filter((c) => ids.has(c.id)),
    entries: {
      helper: m3.board.entries.right,
      S: m4.board.entries.left,
      L: transport?.stack?.[0].board.entries.left ?? m3.board.entries.left,
    },
  };
  const balls = [],
    history = [],
    events = [];
  let status = 'ready',
    tick = 0,
    started = 0,
    waiting = null,
    inlet,
    old;
  function canDrop(m, i) {
    if (status === 'running' || status === 'fail') return false;
    if (m === 'B') return i === 'helper' && !waiting;
    return m === 'C' && waiting === 'B' && (i === 'S' || i === 'L');
  }
  function drop(material, key, offset = 0) {
    if (!canDrop(material, key)) throw Error('Inlet or room not ready');
    const {position, velocity} =
      key === 'L' && transport?.release
        ? transport.release(offset)
        : key === 'S'
          ? m4.release('left', offset)
          : m3.release(key === 'helper' ? 'right' : 'left', offset);
    balls.push({...admit(world, material, position, velocity), visits: []});
    inlet = key;
    started = tick;
    old = d.word();
    status = 'running';
    events.length = 0;
  }
  function observe(ball) {
    const {prev, body, material} = ball,
      q = localPosition(body),
      v = body.linvel();
    const event = (port) => {
      if (!port) return;
      const record = {
        port,
        tick,
        material,
        position: q,
        velocity: Object.values(v),
        spin: Object.values(body.angvel()),
      };
      events.push(record);
      ball.visits.push(record);
    };
    sample(prev, q, v, tick, event);
    ball.prev = q;
  }
  // Passive, reusable room-local planes. The enclosing world owns time.
  function sample(prev, q, v, tick, event) {
    for (const feed of [m3, m4]) {
      const mark = {};
      feed.observe(mark, prev, q, tick);
      if (mark.merge) event(mark.merge.port);
    }
    event(transport?.crossing?.(prev, q));
    event(b.crossing(prev, q));
    event(phases.crossing(prev, q));
    event(d.crossing(prev, q));
    for (const s of sorters) {
      const port = s.observe(prev, q, v);
      if (port) event(s.id + '.' + (port === 'far' ? 'control' : 'helper'));
    }
  }
  function step() {
    if (status !== 'running') return;
    transport?.advance((tick + 1) / 960);
    advance(world, balls, sorters);
    tick++;
    for (const ball of balls) if (!ball.terminal) observe(ball);
    const preload = inlet === 'helper',
      blind = inlet === 'L',
      elapsed = tick - started;
    const terminal = [
      'S0.control',
      'S1.control',
      'S0.helper',
      'S1.helper',
      'H.return',
      'C.return',
      'C.exit',
    ];
    for (const ball of balls) {
      const last = ball.visits.at(-1)?.port;
      if (!ball.terminal && terminal.includes(last) && !transport?.connected.includes(last)) {
        ball.terminal = last;
        world.removeRigidBody(ball.body);
        ball.body = null;
      }
    }
    const held = !!balls[0].body && b.held(balls[0].prev);
    const escaped = balls.some((ball) => ball.body && ball.prev[1] < -16);
    const settled = isSettled();
    const rearmed =
      blind &&
      transport &&
      held &&
      balls[0].visits.at(-1)?.port === 'merge3.out' &&
      balls[1].terminal === 'C.exit' &&
      tick - balls[0].visits.at(-1).tick >= 1440;
    if (
      !(blind && transport && balls[1].terminal && balls[1].terminal !== 'C.exit') &&
      !escaped &&
      !rearmed &&
      elapsed < (preload ? 1440 : transport && blind ? 245760 : 5760) &&
      !(settled && !preload && (blind ? balls.every((ball) => ball.terminal) : balls[1].terminal))
    )
      return;
    const phase = phases.words(),
      word = d.word(),
      poses = phase.C === 1 && phase.H === 1;
    const observed = (material) =>
      events
        .filter((e) => e.material === material)
        .map((e) => e.port)
        .join(' ');
    const dOut = old ? 'D.left' : 'D.right',
      sorter = 'S' + (1 - old);
    const cPass =
      observed('C') ===
      crossings('L.out', 'B.out', 'X.control', 'C.return', 'B.out', 'X.control', 'C.exit');
    const bPass =
      observed('B') ===
      crossings(
        'B.out',
        'X.helper',
        'H.data',
        dOut,
        sorter + '.helper',
        'B.out',
        'X.helper',
        'H.return',
      );
    const pass =
      held &&
      settled &&
      poses &&
      !escaped &&
      (blind
        ? rearmed && bPass && cPass && word !== old
        : preload
          ? observed('B') === 'merge3.out' && word === old
          : observed('B') === '' &&
            observed('C') === crossings('S.out', dOut, sorter + '.control') &&
            word !== old);
    const stop = balls.map((ball) => ball.terminal).filter(Boolean);
    const cause = pass
      ? null
      : escaped
        ? 'escaped'
        : blind && stop.length === 2
          ? 'Open returns at ' + stop.join(' and ')
          : !settled
            ? 'hinge not ready'
            : !held && !blind
              ? 'first marble lost'
              : 'incomplete route';
    status = pass ? (preload ? 'waiting' : 'pass') : 'fail';
    waiting = pass ? 'B' : null;
    const exit = pass && !preload ? boundaryExit(balls[1].terminal) : null;
    history.push({
      status,
      material: balls.at(-1).material,
      inlet,
      exit,
      tick,
      elapsed,
      old,
      word,
      phase,
      held,
      settled,
      cause,
      events: [...events],
      balls: balls.map(({material, prev, terminal}) => ({material, position: prev, terminal})),
    });
    if (pass && !preload) balls.pop();
  }
  function isSettled() {
    return (
      phases.ready() &&
      Math.abs(Math.abs(d.angle()) - 0.4) < 0.03 &&
      Math.abs(d.mover.angvel().z) < 0.15 &&
      Math.abs(b.angle()) < 0.05 &&
      Math.abs(b.mover.angvel().z) < 0.15
    );
  }
  function snapshot() {
    return {
      mechanisms: transport?.mechanisms?.(),
      poses: {[b.poseKey]: b.pose(), D: d.pose(), ...phases.poses()},
      word: d.word(),
      balls: balls
        .filter((ball) => ball.body)
        .map((ball) => ({material: ball.material, position: ball.prev})),
    };
  }
  return {
    board,
    station: {sample, isSettled, b, phases, d, m3, m4, transport, sorters},
    topology: transport?.topology,
    plan: transport?.plan,
    returnExp: transport?.returnExp,
    routes: transport?.routes,
    geometry,
    display,
    transforms,
    radius,
    history,
    snapshot,
    drop,
    canDrop,
    step,
    dispose: () => {
      if (!sharedWorld) world.free();
    },
    get events() {
      return events;
    },
    get locations() {
      return balls.map((ball) => ball.prev);
    },
    get tick() {
      return tick;
    },
    get status() {
      return status;
    },
    get waiting() {
      return waiting;
    },
  };
}
