import {pathFixture} from './fixture.js';

// Trace only explicitly instrumented, unbranched paths. An unknown switch
// needs its own release and observation rules. Never guess which way it went.
function fixtures(component, circuit, {inputs, outputs}) {
  const leaves = new Map(component.compile().leaves.map(({node}) => [node.placement.id, node]));
  const exits = new Map(Object.entries(outputs).map(([port, socket]) => [socket.component, port]));
  const routes = new Map();
  for (const [port, start] of Object.entries(inputs)) {
    const path = [], restrictions = new Set();
    let socket = start;
    while (socket) {
      const leaf = leaves.get(socket.component), part = leaf.placement;
      const {fixture, inputs, outputs} = part.component;
      if (!fixture || inputs.length !== 1 || outputs.length !== 1) break;
      // A single test marble keeps its material through every socket.
      // Both the declared leaf and the installed part may restrict it.
      for (const node of [leaf, part.component]) {
        restrictions.add(node.inputTypes[inputs[0]]);
        restrictions.add(node.outputTypes[outputs[0]]);
      }
      path.push(part);
      socket = circuit.next(part.id, outputs[0]);
    }
    // No cycle is reachable from an exposed inlet in a one-to-one path.
    if (socket || !path.length) continue;
    const exit = exits.get(path.at(-1).id);
    if (!exit) continue;
    restrictions.add(component.outputTypes[exit]);
    const allowed = [...restrictions];
    const materials = component.inputTypes[port].filter(m => allowed.every(types => types.includes(m)));
    if (materials.length) routes.set(port, {...pathFixture(circuit, path), exit, materials});
  }
  return routes;
}

// Keep the low-level world API for experiments with prescribed coordinates.
// Named admissions reuse a single test marble and wait for a measured exit.
export function instrumentPaths(world, component, circuit, plan) {
  const routes = fixtures(component, circuit, plan);
  const history = [];
  let current, previous, id, status = 'ready';
  function canDrop(material, port) {
    return (status === 'ready' || status === 'pass') &&
      routes.get(port)?.materials.includes(material) === true;
  }
  return {
    ...world, component, history, canDrop,
    get status() { return status; },
    drop(material, inlet) {
      if (!canDrop(material, inlet)) throw Error('Not ready for ' + material + ' at ' + inlet);
      const route = routes.get(inlet);
      const {marble} = route;
      if (id === undefined) {
        const used = new Set(world.snapshot().marbles.map(m => m.id));
        let key = marble.id, i = 0;
        while (used.has(key)) key = marble.id + ++i;
        world.addMarble({...marble, id: key});
        id = key;
        previous = world.snapshot(id);
      } else {
        previous = world.releaseMarble(id, marble.position, marble.velocity);
      }
      route.resetObservation(previous.time);
      current = {route, material, inlet};
      status = 'running';
    },
    step() {
      if (status === 'closed') throw Error('Session closed');
      world.step();
      if (!current) return;
      const snapshot = world.snapshot(id);
      const {route, material, inlet} = current;
      const result = route.observe(previous, snapshot);
      previous = snapshot;
      if (!result) return;
      status = result.status === 'exited' ? 'pass' : 'fail';
      history.push({inlet, material, time: result.time, status,
        exit: status === 'pass' ? route.exit : null,
        ...(status === 'fail' && {reason: result.status})});
      current = undefined;
    },
    dispose() {
      if (status !== 'closed') world.dispose();
      status = 'closed';
    },
  };
}
