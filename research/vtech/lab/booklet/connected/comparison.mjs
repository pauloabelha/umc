import {boardCore} from './contract.mjs';

// Post-run only. Each plane in a Shared bit observes an immediate child's
// outlet. Project the abstract paths to these ports per marble, so different
// arrival times of B and C do not impose an arbitrary global interleaving.
export function compareTrace(word, row, component, {core=boardCore, inlets=['in']}={}) {
  if (!Number.isInteger(word) || word < 0 || word > 3)
    return {ok: false, errors: ['invalid initial word']};
  const node = core(word);
  const rooms = node.children.filter((c) => c.probe?.digits);
  const setup = row.inlet === 'helper';
  const errors = [];
  const check = (condition, message) => {
    if (!condition) errors.push(message);
  };
  const expected = new Map(),
    observed = new Map();
  const add = (map, id, port) => {
    if (!map.has(id)) map.set(id, []);
    map.get(id).push(port);
  };
  const helpers = rooms.map((room) => 'helper@' + room.id);
  const balls = row.balls ?? [];
  const control = balls.find((b) => b.material === 'C');
  const token = {material: 'C', id: control?.id ?? 'missing'};
  const materials = new Map(helpers.map((id) => [id, 'B']));
  const session = node.session();
  let exit = null;
  // A physical board inserts transport between the original components.
  // Their names are unconstrained, including names starting with "wire-".
  const original = new Set(node.children.map(child => child.id));
  const tracks = new Map((component?.children ?? [])
    .filter(child => !original.has(child.id))
    .map(child => [child.id, child]));
  const trackOutputs = new Set([...tracks.values()].flatMap(track =>
    track.children.flatMap(child => child.outputs.map(port => child.id + '.' + port))));
  if (setup) {
    for (const room of rooms) {
      const target = room.wires.find((w) => w.to === room.id + '/B.in');
      add(expected, 'helper@' + room.id, target.from);
    }
  } else {
    check(inlets.includes(row.inlet), 'wrong request inlet');
    check(/^control@[1-9][0-9]*$/.test(token.id), 'missing control identity');
    materials.set(token.id, 'C');
    const result = session.run({[row.inlet]: [token]});
    exit = node.outputs.find((p) => result.outputs[p].includes(token));
    const planes = new Set(
      node.children
        .flatMap((child) => (child.probe?.digits ? child.children : [child]))
        .flatMap((c) => c.outputs.map((p) => c.id + '.' + p)),
    );
    // Follow each crossed inter-room wire through the real transport
    // component. A missing run of planes is an error even if C later exits.
    const rails = new Map();
    if (component) {
      for (const {from, to} of component.wires) {
        const [owner] = to.split('.');
        if (tracks.has(owner)) rails.set(from, tracks.get(owner));
      }
    }
    for (const {from, token: t} of result.paths) {
      if (planes.has(from)) add(expected, t.id, from);
      const rail = rails.get(from);
      if (!rail) continue;
      const passage = rail.session().run({in: [t]});
      check(passage.ready && passage.outputs.out[0] === t, 'failed semantic passage on ' + from);
      for (const {id, output} of passage.events) add(expected, t.id, id + '.' + output);
    }
    check(control?.terminal === exit, 'control did not exit at ' + exit);
  }
  check(balls.length === materials.size, 'wrong marble count');
  for (const [id, material] of materials) {
    const ball = balls.find((b) => b.id === id);
    check(ball?.material === material, id + ' missing or changed material');
    if (material === 'B') check(!ball?.terminal, id + ' escaped');
  }
  check(
    Number.isInteger(row.tick) &&
      Number.isInteger(row.elapsed) &&
      row.elapsed > 0 &&
      row.tick >= row.elapsed,
    'invalid duration',
  );
  let last = row.tick - row.elapsed;
  for (const event of row.events) {
    const {id, material, tick, port} = event;
    check(materials.get(id) === material, id + ' has unexpected material');
    check(tick >= last && tick <= row.tick, id + ' has inconsistent clock');
    last = tick;
    if (
      rooms.some((room) => port.startsWith(room.id + '/')) ||
      node.children.some(c=>!c.probe?.digits && c.outputs.some(p=>c.id+'.'+p===port)) ||
      trackOutputs.has(port)
    )
      add(observed, id, port);
  }
  for (const id of new Set([...expected.keys(), ...observed.keys()])) {
    const want = (expected.get(id) ?? []).join(' '),
      got = (observed.get(id) ?? []).join(' ');
    check(want === got, id + ' expected [' + want + '], observed [' + got + ']');
  }
  const target = rooms.reduce(
    (value, {id}, i) => value + session.state.children[id].children[id + '/D'].value * 2 ** i,
    0,
  );
  const lastPort = expected.get(token.id)?.at(-1);
  const terminal = row.events.find((e) => e.id === token.id && e.port === lastPort);
  check(row.old === word, 'wrong initial word');
  check(row.word === target, 'expected retained word ' + target);
  check(row.exit === exit, 'expected exit ' + exit);
  check(row.exitTick === (setup ? null : terminal?.tick), 'wrong exit tick');
  check(
    row.phase?.length === rooms.length && row.phase.every((p) => p.C === 1 && p.H === 1),
    'phase not restored',
  );
  check(row.held && row.settled, 'missing resident or moving mechanism');
  check(row.status === (setup ? 'waiting' : 'pass') && !row.cause, row.cause ?? 'wrong status');
  return {ok: !errors.length, errors};
}
