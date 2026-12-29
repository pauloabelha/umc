import {VTechBuilder} from '../library/physical-plan.mjs';

// Project kit events onto their owners. A marble can be in a receiver, on
// an inter-device wire, retained in a tray, or outside a public outlet.
export function kitSession(component) {
  const session = new VTechBuilder(component).semantic();
  const owner = new Map(
    component.children.flatMap((child) => [child, ...child.children].map((part) => [part.id, child.id])),
  );
  const marbles = {B: null, C: null};
  let requests = 0,
    exit = null;
  const project = (socket) => {
    const [id, port] = socket.split('.');
    return id === component.id ? port : owner.get(id);
  };
  const edges = component.wires.map(({from, to}) => ({
    from,
    to,
    source: project(from),
    destination: project(to),
  }));
  function locate(state) {
    for (const token of state.held ?? []) marbles[token.material] = owner.get(state.id);
    for (const [socket, group] of Object.entries(state.pending ?? {}))
      for (const token of group) marbles[token.material] = project(socket);
    for (const child of Object.values(state.children ?? {})) locate(child);
  }
  function snapshot(result) {
    locate(session.state);
    const pose = session.state.children.D.value;
    return {
      marbles: {...marbles},
      bits: {D: pose},
      pose,
      exit,
      requests,
      ready: result?.ready ?? true,
      events: result?.events ?? [],
      paths: result?.paths ?? [],
    };
  }
  function step(inlet) {
    let arrivals;
    if (inlet) {
      exit = null;
      arrivals = {[inlet]: [{material: 'C', id: 'control-' + ++requests}]};
    }
    const result = session.step(arrivals);
    for (const [port, out] of Object.entries(result.outputs))
      for (const token of out) {
        marbles[token.material] = port;
        if (token.material === 'C') exit = port;
      }
    return snapshot(result);
  }
  return {edges, snapshot, step};
}
