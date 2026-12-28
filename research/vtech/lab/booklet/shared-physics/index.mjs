// Read-only port observers for the connected single- and mixed-marble tests.
import {initPhysics} from '../../m56/physics.mjs';
import {PITCH} from '../../m56/catalog.mjs';
import {sort} from '../mechanisms/contracts.mjs';
import {localPosition, xyz} from './sorter.mjs';
import {
  admit,
  advance,
  radius,
  sharedBoard,
  branchBoard,
  phaseBoard,
  createWorld,
  buildBarrel,
  buildBranch,
  attachPhases,
} from './components.mjs';
export * from './components.mjs';
const zero = [0, 0, 0];
const relative = (q, origin) => q.map((v, i) => v - origin[i]);
export const createSharedPhysics = (options = {}) => create(sharedBoard, options);
export const createPhasePhysics = (options = {}) => create(phaseBoard, options);
export const createBranchPhysics = (options = {}) => create(branchBoard, options);

async function create(template, {bit = 0, cut = null, fieldOff = false, settings = {}, feed = null}) {
  await initPhysics();
  const pair = template !== branchBoard;
  const edge = template.edges.find((e) => e.from === cut);
  if (cut && !edge) throw Error('Unknown handoff ' + cut);
  const omitted = cut?.startsWith('D.') ? cut : edge?.to.split('.')[0];
  const world = createWorld();
  const source = pair
    ? buildBarrel(world, settings, omitted, fieldOff)
    : buildBranch(world, bit, settings, omitted, fieldOff);
  const phases =
    template === phaseBoard ? attachPhases(world, source.sorters[0], settings, edge?.to) : null;
  const approach = feed?.(world, source.d ?? source);
  const components = [
    source,
    ...source.sorters,
    ...(phases ? [phases] : []),
    ...(approach ? [approach] : []),
  ];
  const geometry = components.flatMap((c) => c.geometry);
  const transforms = Object.assign({}, ...components.map((c) => c.transforms));
  const display = Object.assign({}, ...components.map((c) => c.display));
  const ids = new Set(geometry.map((g) => g.id));
  const children = [...template.children, ...(approach?.board?.children ?? [])].filter((c) =>
    ids.has(c.id),
  );
  const board = {
    ...template,
    children,
    edges: [...(approach?.board?.edges ?? []), ...template.edges],
    entries: approach?.board?.entries ?? template.entries,
  };
  if (children.length !== ids.size)
    throw Error('Geometry and placed part IDs differ: ' + [...ids].join(','));
  let tick = 0,
    started = 0,
    status = 'ready',
    waiting = null,
    old = bit;
  let balls = [],
    startPhase;
  const history = [];
  function drop(material, inlet = 'in', offset = 0) {
    if (status === 'running' || status === 'fail') throw Error('Not ready');
    if (!['B', 'C'].includes(material) || material === waiting) throw Error('Invalid material');
    if (!approach && inlet !== 'in') throw Error('Invalid inlet');
    const {position, velocity = zero} = approach
      ? approach.release(inlet, offset)
      : {position: source.entry.map((x, i) => x + (i === 2 ? PITCH * offset : 0))};
    if (balls.some((b) => Math.hypot(...relative(position, xyz(b.body))) < 2 * radius * PITCH))
      throw Error('Inlet blocked');
    balls.push({...admit(world, material, position, velocity), inlet, entry: null, exit: null});
    started = tick;
    if (!pair) old = source.word();
    if (phases && balls.length === 1) startPhase = phases.words();
    status = 'running';
  }

  function observe(ball) {
    const {body, prev} = ball;
    const q = localPosition(body),
      v = body.linvel();
    const event = (port) => ({
      tick,
      port,
      position: q,
      velocity: Object.values(v),
      spin: Object.values(body.angvel()),
    });
    approach?.observe?.(ball, prev, q, tick);
    const tip = source.crossing(prev, q);
    if (tip && !ball.entry) ball.entry = event(tip);
    for (const s of source.sorters) {
      const port = s.observe(prev, q, v);
      if (!port) continue;
      ball.handoff ??= event(s.id + '.' + (port === 'near' ? 'helper' : 'control'));
      break;
    }
    if (phases) {
      const port = phases.crossing(prev, q);
      if (port) ball.exit = event(port);
    } else ball.exit = ball.handoff;
    if (ball.exit) {
      world.removeRigidBody(body);
      ball.body = null;
    }
    ball.prev = q;
  }

  function step() {
    if (status !== 'running') return;
    advance(world, balls, source.sorters);
    tick++;
    for (const ball of balls) if (ball.body) observe(ball);
    const elapsed = tick - started,
      first = pair && balls.length === 1;
    const angle = source.angle(),
      angularVelocity = source.mover.angvel().z;
    const settled =
      (!phases || phases.ready()) &&
      (pair ? Math.abs(angle) < 0.05 : Math.abs(Math.abs(angle) - 0.4) < 0.03) &&
      Math.abs(angularVelocity) < 0.15;
    const escaped = balls.some((b) => b.body && b.prev[1] < (phases ? -6 : -2));
    if (
      !escaped &&
      elapsed < (first ? 1440 : 3840) &&
      !(!first && balls.every((b) => b.exit) && settled)
    )
      return;
    const held = first && !!balls[0].body && source.held(balls[0].prev);
    const word = source.word?.();
    const phase = phases?.words();
    const pass =
      settled &&
      (first
        ? held
        : balls.every((ball) => {
            const expected = pair ? 'X' : 'S' + (1 - old);
            const id = ball.material === 'C' ? 'C' : 'H';
            const expectedRail =
              phases &&
              (startPhase[id] ? (id === 'C' ? 'return' : 'data') : id === 'C' ? 'exit' : 'return');
            return (
              (!phases ||
                (phase[id] !== startPhase[id] && ball.exit?.port === id + '.' + expectedRail)) &&
              (!approach?.neck || ball.merge) &&
              ball.entry?.port === (pair ? 'B.out' : old ? 'D.left' : 'D.right') &&
              ball.handoff?.port === expected + '.' + sort(ball.material)
            );
          }) &&
          (pair || word === 1 - old));
    status = !pass ? 'fail' : first ? 'waiting' : 'pass';
    waiting = pass && first ? balls[0].material : null;
    const records = balls.map(({material, inlet, entry, exit, prev, merge, handoff}) => ({
      material,
      inlet,
      merge,
      entry,
      handoff: phases ? handoff : undefined,
      exit,
      position: prev,
    }));
    const exit =
      records
        .map((b) => b.exit?.port)
        .filter(Boolean)
        .join(' + ') || null;
    const cause = pass
      ? null
      : escaped
        ? 'escaped'
        : !settled
          ? 'hinge not ready'
          : first
            ? 'first marble lost'
            : records.some((b) => !b.exit)
              ? 'outlet timeout'
              : 'unexpected outlet or pose';
    history.push({
      status,
      material: records.at(-1).material,
      tick,
      elapsed,
      angle,
      angularVelocity,
      settled,
      held,
      old: pair ? undefined : old,
      word,
      startPhase,
      phase,
      exit,
      balls: records,
      cause,
    });
    if (status === 'pass') balls = [];
  }
  function snapshot() {
    const pose = source.pose();
    return {
      pose,
      poses: {[source.poseKey]: pose, ...phases?.poses()},
      word: source.word?.(),
      balls: balls.filter((b) => b.body).map((b) => ({material: b.material, position: b.prev})),
    };
  }
  return {
    board,
    geometry,
    display,
    transforms,
    radius,
    history,
    snapshot,
    drop,
    step,
    dispose: () => world.free(),
    get status() {
      return status;
    },
    get waiting() {
      return waiting;
    },
    get tick() {
      return tick;
    },
  };
}
export {createRoomPhysics, createPoweredRoomPhysics} from './room.mjs';
