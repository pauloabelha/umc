import {poweredRoom} from '../library/powered.mjs';
import {modelGeometry} from '../m08/dynamics.mjs';

// Discrete markers belong to the last contacted leaf. The rig supplies its
// installed parts, setup mouth and initial transforms. No dynamics are stepped.
export function createRoomSemantics(rig, bit) {
  const node = poweredRoom(bit, rig.routes),
    initial = rig.snapshot();
  const {board} = rig;
  const installed = new Set([...board.children, ...rig.returnExp.parts].map((p) => p.id));
  function verify(part) {
    if (!part.children.length && !installed.delete(part.id))
      throw Error('Missing installed component ' + part.id);
    part.children.forEach(verify);
  }
  verify(node);
  if (installed.size) throw Error('Unwired installed components ' + [...installed].join(', '));
  const marker = (key) => board.entries[key].split('.')[0];
  const preload = node.children
    .flatMap((child) => child.wires)
    .find((w) => w.to === board.entries.helper);
  if (!preload) throw Error('Unknown helper mouth');
  let state = node.initialState();
  // The ordinary room contract starts with a resident in the tray. In this
  // interactive fixture the user places that same marble at the setup mouth.
  const tray = () => state.children.B.children['B/tray'];
  const helper = tray().held.pop();
  const held = () => tray().held[0] === helper;
  const value = (id) => state.children[id].value;
  const history = [],
    events = [],
    balls = new Map();
  const mark = (token, at) => balls.set(token.id, {...token, at});
  let status = 'ready',
    tick = 0,
    started = 0,
    request = null,
    old = bit,
    exit = null,
    activeIds = [];
  function canDrop(material, inlet) {
    if (status === 'running' || status === 'fail') return false;
    if (material === 'B') return !held() && inlet === 'helper';
    return material === 'C' && held() && (inlet === 'S' || inlet === 'L');
  }
  function drop(material, inlet) {
    if (!canDrop(material, inlet)) throw Error('Inlet or room not ready');
    const token = material === 'B' ? helper : {material, id: 'control@' + tick};
    old = value('D');
    started = tick;
    exit = null;
    events.length = 0;
    request = {token, inlet};
    if (token === helper) state.pending[preload.from] = [token];
    mark(token, marker(inlet));
    activeIds = [marker(inlet)];
    status = 'running';
  }
  function step() {
    if (status !== 'running') return;
    const {token, inlet} = request;
    const incoming = tick === started && token !== helper ? {[inlet]: [token]} : {};
    const r = node.step(incoming, state);
    tick++;
    state = r.state;
    activeIds = [];
    for (const event of r.events) {
      const {id: leaf, input, output, emitted} = event;
      if (!activeIds.includes(leaf)) activeIds.push(leaf);
      for (const t of emitted.length ? emitted : [event.token]) {
        mark(t, leaf);
        events.push({
          tick,
          leaf,
          id: t.id,
          material: t.material,
          input,
          output,
          port: leaf + '.' + (output ?? input),
        });
      }
    }
    for (const [port, tokens] of Object.entries(r.outputs))
      for (const t of tokens) {
        if (exit || t !== token) throw Error('Unexpected marble at ' + port);
        exit = port;
        balls.delete(t.id);
      }
    if (!r.ready) return;
    const phase = {C: value('C'), H: value('H')};
    const settled = held() && phase.C === 1 && phase.H === 1;
    status = !settled ? 'fail' : token === helper ? 'waiting' : exit ? 'pass' : 'fail';
    history.push({
      status,
      material: token.material,
      inlet,
      exit,
      tick,
      elapsed: tick - started,
      old,
      word: value('D'),
      phase,
      held: held(),
      settled,
      cause: status === 'fail' ? 'Incomplete shared-room passage' : null,
      events: [...events],
      balls: [...balls.values()],
    });
  }
  function snapshot() {
    const poses = {...initial.poses};
    for (const id of ['C', 'H', 'D']) {
      const angle = ((value(id) ? -1 : 1) * modelGeometry.angle) / 2;
      poses[id] = {...poses[id], rotation: [0, 0, Math.sin(angle), Math.cos(angle)]};
    }
    return {
      poses,
      mechanisms: initial.mechanisms,
      word: value('D'),
      balls: [...balls.values()],
      active: activeIds[0] ?? null,
      activeIds,
    };
  }
  return {
    node,
    board,
    history,
    events,
    drop,
    canDrop,
    step,
    snapshot,
    get tick() {
      return tick;
    },
    get status() {
      return status;
    },
    get waiting() {
      return held() ? 'B' : null;
    },
  };
}
