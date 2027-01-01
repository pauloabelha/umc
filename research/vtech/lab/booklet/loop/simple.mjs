// Closed transport from the public parts lab. No rocker and no external
// trigger. Loading places a single identified sphere on the intake.
import {makeExperiment} from '../../../../../src/simulator/catalog.js';
import {Component} from '../../../../../src/component.js';
import {Circuit} from '../../../../../src/circuit.js';
import {physicalWorld} from '../../../../../src/backends/physical.js';
import {drivePose} from '../../../../../src/geometry/transforms.js';
import {describeParts} from '../m08/assembly.mjs';
import {describe, startAt, step} from '../library/index.mjs';

export const simpleExperiment = () => makeExperiment({component: 'closed-loop'});

// A named cut is a diagnostic on a single socket. The physical test places
// a 2 mm shutter across that joint, preserving the other eight and the
// original intake. It lowers on a fixed clock between the first return
// (5.83 s in the reference run) and the second discharge (9.20 s).
// No detector or simulation result triggers or moves the shutter.
function testStop(circuit, {component, port}) {
  const {position, normal} = circuit.port(component, port);
  const {width, wallHeight} = circuit.instances.find((i) => i.id === component).component.evidence
    .dimensions;
  const pose = (time, y) => ({time, position: [0, wallHeight / 2 + y, 0], rotation: [0, 0, 0, 1]});
  const frames = [pose(0, 0.12), pose(7, 0.12), pose(8, 0), pose(120, 0)];
  const plate = new Component({
    name: 'Socket obstruction',
    ports: {},
    expectedDuration: 0,
    evidence: {source: 'Diagnostic fixture', scope: 'Laboratory shutter for obstruction trials.'},
    semantic() {
      throw Error('No ports on test fixture');
    },
    physical(id) {
      return {
        bodies: [
          {
            id: id + '/plate',
            motion: 'kinematic',
            shape: {kind: 'box', size: [0.002, wallHeight, width]},
            position: frames[0].position,
            rotation: frames[0].rotation,
            drive: {period: 120, frames},
            friction: 0.25,
            restitution: 0,
            color: '#d34029',
          },
        ],
      };
    },
  });
  const fixture = plate.instantiate('stop', {position, yaw: Math.atan2(-normal[2], normal[0])});
  return new Circuit([...circuit.instances, fixture], {connections: circuit.connections});
}

export async function createSimple({
  mode = 'physics',
  cut = false,
  material = 'B',
  base = simpleExperiment(),
  builder,
  component = builder?.component,
} = {}) {
  if (!['semantic', 'physics'].includes(mode) || !['B', 'C'].includes(material))
    throw Error('Invalid run');
  const {marble, observe} = base;
  const physics = mode === 'physics';
  const {instances, connections} = base.circuit;
  const edge = connections.find((c) => c.from.component + '.' + c.from.port === cut);
  if (typeof cut !== 'boolean' && !edge) throw Error('Unknown cut ' + cut);
  let circuit = base.circuit;
  if (cut === true) {
    // The reader's Cut return removes the entire rail and both links.
    const keep = (id) => id !== 'return-track';
    circuit = new Circuit(
      instances.filter((i) => keep(i.id)),
      {
        connections: connections.filter((c) => keep(c.from.component) && keep(c.to.component)),
      },
    );
  } else if (edge && physics) circuit = testStop(circuit, edge.from);
  const exp = {...describeParts(circuit), entry: marble.position, radius: marble.radius, material};
  const drives = exp.bodies.filter((b) => b.drive);
  const events = [];
  const world = !physics
    ? null
    : (builder || component) && !cut
      ? await (builder ?? component).physics({timestep: 1 / 960})
      : await physicalWorld(circuit, {timestep: 1 / 960});
  world?.addMarble({...marble, mass: material === 'B' ? marble.mass : 2 * marble.mass});
  const node = physics
    ? null
    : cut === true
      ? circuit.contract({id: 'simple-loop'})
      : (component ?? describe(null, 'simple-loop', base));
  let state = physics ? null : startAt(node, 'elevator.in', {id: marble.id, material});
  let ticks = 0,
    laps = 0,
    previousLap = 0,
    reason = '',
    active = 'elevator',
    position = exp.entry;
  const snapshot = () => ({
    status: reason ? 'failed' : 'running',
    reason,
    laps,
    current: {
      position,
      component: active,
      time: physics ? ticks / 960 : ticks,
      mechanisms: physics ? drives.map((b) => ({id: b.id, ...drivePose(b.drive, ticks / 960)})) : [],
    },
  });
  function advance() {
    ticks++;
    let next;
    if (world) {
      world.step();
      const q = world.snapshot(marble.id);
      const result = observe({position}, q);
      position = q.position;
      if (result || ticks - previousLap > 20 * 960) {
        reason = result?.status ?? 'return timeout';
        return;
      }
      if (q.component === active) return;
      next = q.component;
    } else {
      let result;
      try {
        result = step(node, {}, state, edge && ticks > connections.length ? {cut} : undefined);
      } catch (error) {
        if (!edge || error.message !== 'Disconnected output ' + cut) throw error;
        position = circuit.port(active, 'out').position;
        reason = error.message;
        return;
      }
      state = result.state;
      if (result.events.length !== 1 || result.events[0].id !== active) throw Error('Visitor lost');
      position = circuit.port(active, 'out').position;
      // A parent port aliases a leaf socket. Preserve the next physical ID.
      if (Object.values(result.outputs).some((group) => group.length)) next = null;
      else next = circuit.next(active, 'out')?.component;
      if (!next) {
        reason = 'Disconnected ' + active + '.out';
        return;
      }
    }
    const lap = next === 'elevator';
    if (lap) {
      laps++;
      previousLap = ticks;
    }
    events.push({
      component: active,
      marble: marble.id,
      material,
      tick: ticks,
      output: 'out',
      lap,
      laps,
      position,
    });
    active = next;
  }
  return {
    exp,
    events,
    snapshot,
    step(n = 1) {
      for (let i = 0; i < n && !reason; i++) advance();
      return snapshot();
    },
    dispose: () => world?.dispose(),
  };
}
