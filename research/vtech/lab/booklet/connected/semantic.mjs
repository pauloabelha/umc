import {VTechBuilder} from '../library/physical-plan.mjs';
import {checkInventory} from './contract.mjs';
import {modelGeometry} from '../m08/dynamics.mjs';

// A single retained session for the whole installation. Once a C leaves the
// board, B may still be in flight. Quiescence is checked independently.
export function createBoardSemantics(rig) {
  checkInventory(rig);
  const {component, rooms} = rig;
  const initial = rig.snapshot();
  const session = new VTechBuilder(component).semantic();
  const {state: setup} = session;
  const sensors = rooms.map(({id, board}, index) => {
    const room = component.children.find((node) => node.id === id);
    const key = (part) => id + '/' + part;
    const read = () => session.state.children[id].children;
    const tray = () => read()[key('B')].children[key('B/tray')];
    const value = (part) => read()[key(part)].value;
    const phase = () => ({C: value('C'), H: value('H')});
    const marker = (inlet) => key(board.entries[inlet].split('.')[0]);
    const entrance = room.children
      .flatMap((node) => node.wires)
      .find((w) => w.to === key(board.entries.helper));
    if (!entrance) throw Error('Missing setup inlet at ' + id);
    // Transfer the room's own resident to its setup mouth on first admission.
    const helper = tray().held.pop();
    const held = () => tray().held[0] === helper;
    function preload() {
      setup.children[id].pending[entrance.from] = [helper];
      setup.active.push(id);
      mark(helper, marker('helper'));
    }
    function snapshot() {
      const frame = initial.rooms[index];
      const poses = {...frame.poses};
      for (const part of ['C', 'H', 'D']) {
        const angle = ((value(part) ? -1 : 1) * modelGeometry.angle) / 2;
        poses[part] = {...poses[part], rotation: [0, 0, Math.sin(angle), Math.cos(angle)]};
      }
      return {...frame, id, word: value('D'), poses};
    }
    return {id, marker, held, phase, preload, snapshot, value};
  });
  const read = () => sensors.reduce((word, r, i) => word + r.value('D') * 2 ** i, 0);
  const balls = new Map(),
    history = [],
    events = [];
  let tick = 0,
    started = 0,
    sequence = 0,
    status = 'ready',
    old,
    inlet,
    request,
    exit,
    exitTick,
    activeIds = [];
  function mark(token, leaf) {
    balls.set(token.id, {...token, at: leaf});
    if (!activeIds.includes(leaf)) activeIds.push(leaf);
  }
  function canDrop(material, port) {
    if (status === 'ready') return material === 'B' && port === 'helper';
    return (
      (status === 'waiting' || status === 'pass') && material === 'C' && component.inputs.includes(port)
    );
  }
  function drop(material, port) {
    if (!canDrop(material, port)) throw Error('Not ready for ' + material + ' at ' + port);
    activeIds = [];
    events.length = 0;
    old = read();
    started = tick;
    inlet = port;
    exit = null;
    exitTick = null;
    status = 'running';
    if (material === 'B') {
      for (const sensor of sensors) sensor.preload();
      return;
    }
    const [id, input] = component.wires.find((w) => w.from === component.id + '.' + port).to.split('.');
    request = {material, id: 'control@' + ++sequence};
    mark(request, sensors.find((r) => r.id === id).marker(input));
  }
  function step() {
    if (status !== 'running') return;
    const incoming = tick === started && request ? {[inlet]: [request]} : {};
    const result = session.step(incoming);
    tick++;
    activeIds = [];
    for (const {id: leaf, input, token, output, emitted} of result.events) {
      for (const t of emitted.length ? emitted : [token]) {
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
    for (const [port, tokens] of Object.entries(result.outputs))
      for (const t of tokens) {
        if (exit || t !== request) throw Error('Unexpected marble at ' + port);
        exit = port;
        exitTick = tick;
        balls.delete(t.id);
      }
    if (!result.ready) return;
    const phase = sensors.map((r) => r.phase()),
      held = sensors.every((r) => r.held());
    const settled = held && phase.every(({C, H}) => C === 1 && H === 1);
    const cause = !held
      ? 'helper absent'
      : !settled
        ? 'phase not restored'
        : request && !exit
          ? 'no exit'
          : null;
    status = cause ? 'fail' : request ? 'pass' : 'waiting';
    history.push({
      status,
      old,
      word: read(),
      phase,
      held,
      settled,
      events: [...events],
      tick,
      elapsed: tick - started,
      exit,
      exitTick,
      cause,
      inlet,
      balls: [...balls.values()],
    });
  }
  function snapshot() {
    return {
      word: read(),
      rooms: sensors.map((r) => r.snapshot()),
      balls: [...balls.values()],
      activeIds,
      mechanisms: initial.mechanisms,
    };
  }
  return {
    component,
    rooms,
    links: rig.links,
    dispose: rig.dispose,
    canDrop,
    drop,
    step,
    snapshot,
    history,
    events,
    get tick() {
      return tick;
    },
    get status() {
      return status;
    },
  };
}
