import {makeLoop, u} from './assembly.mjs';
import {candidate} from '../m08/ripple.mjs';
import {physics} from './dynamics.mjs';
import {modelGeometry as g} from '../m08/dynamics.mjs';
export {makeLoop};
const dot = (a, b) => a.reduce((sum, x, i) => sum + x * b[i], 0);
const site = (id) => (id === 'B' || id === 'B-bowl' ? 1 : 0);
const settled = (angle, spin) => Math.abs(Math.abs(angle) - g.angle) < 0.03 && Math.abs(spin) < 0.15;

// Measurements alone: aperture tests do not constrain the rigid bodies.
function observe(circuit) {
  const apertures = new Map();
  for (const {id, component} of circuit.instances) {
    const exits = [];
    for (const [output, p] of Object.entries(component.ports)) {
      if (p.direction !== 'output') continue;
      const {position, normal} = circuit.port(id, output);
      exits.push({position, normal, output});
    }
    apertures.set(id, exits);
  }
  return (id, previous, current) => {
    for (const {position, normal, output} of apertures.get(id) ?? []) {
      const plane = dot(position, normal),
        a = dot(previous, normal) - plane,
        b = dot(current, normal) - plane;
      if (a >= 0 || b < 0) continue;
      const offset = previous.map((x, i) => x + (current[i] - x) * (-a / (b - a)) - position[i]);
      if (normal[1]) {
        if (Math.hypot(offset[0], offset[2]) <= candidate.hole * u) return output;
      } else if (
        Math.abs(offset[0] * normal[2] - offset[2] * normal[0]) <= 0.54 * u &&
        offset[1] > 0 &&
        offset[1] < 0.65 * u
      ) {
        return output;
      }
    }
    return null;
  };
}

export async function createLoop(options = {}) {
  const {bit = 0, mode = 'physics', hz = 960, counter = false} = options;
  if (!['semantic', 'physics'].includes(mode)) throw Error('Unknown Loop layer');
  if (options.disconnect && mode === 'physics') throw Error('Break a physical part with cut');
  const exp = (options.make ?? makeLoop)(options),
    c = exp.circuit,
    events = [],
    token = {id: options.material ?? 'B', material: options.material ?? 'B'};
  const sim = mode === 'physics' ? await physics(exp, options) : null;
  const crossing = observe(c),
    dynamic = exp.bodies.filter((b) => b.motion === 'dynamic');
  const necks = new Map(
    exp.parts.filter((p) => p.kind === 'M-08 funnel').map((p) => [p.id, p.ports.out]),
  );
  let entry = null,
    active = 'funnel',
    input = 'drop',
    pose = bit,
    laps = 0,
    status = 'running',
    reason = '';
  let position = sim?.position ?? exp.entry,
    ticks = 0,
    lastLap = 0,
    startWord = bit;
  const departures = [];
  const angle = (i) => (sim ? sim.angleAt(i) : ((pose >> i) & 1 ? -1 : 1) * g.angle);
  const fail = (message) => {
    status = 'failed';
    reason = message;
  };
  function contact(output) {
    const i = site(active),
      lap = active === 'funnel' && departures.length > 0;
    const ready = settled(angle(i), sim?.spinAt(i) ?? 0);
    const e = {
      tick: ticks,
      component: active,
      output,
      position,
      bit: pose,
      lap: false,
      ready,
      ...(sim
        ? {
            angle: angle(i),
            spin: sim.spinAt(i),
            velocity: sim.velocity,
            ...(necks.has(active) ? {entry} : {}),
          }
        : {}),
    };
    events.push(e);
    if (necks.has(active) && sim && c.next(active, output)) {
      if (!entry?.ready || entry.bit !== pose) {
        fail('Rocker unavailable at neck entry');
        return;
      }
      entry = null;
    }
    if (active === 'A' || active === 'B') departures.push(e);
    if (lap) {
      const exits = departures.every(
        (d, j) =>
          d.ready &&
          d.component === (j ? 'B' : 'A') &&
          ((d.bit >> j) & 1) === Number(d.output === 'right') &&
          ((pose >> j) & 1) === ((d.bit >> j) & 1),
      );
      if (
        !exits ||
        departures.length !== (counter && startWord % 2 ? 2 : 1) ||
        pose !== (startWord + 1) % (counter ? 4 : 2)
      ) {
        fail('Observed exit, rest angle or alternation failed');
        return;
      }
      e.lap = true;
      lastLap = ticks;
      laps++;
      startWord = pose;
      departures.length = 0;
    }
    const next = c.next(active, output);
    if (!next) {
      if (!sim) fail('Disconnected ' + active + '.' + output);
      active = null;
    } else {
      active = next.component;
      input = next.port;
    }
  }
  function advance() {
    ticks++;
    if (sim) {
      sim.step();
      const prev = position;
      position = sim.position;
      pose = sim.bit;
      const mouth = necks.get(active);
      if (mouth) {
        const neck = mouth[1] + candidate.neck * u,
          i = site(active);
        if (
          prev[1] > neck &&
          position[1] <= neck &&
          Math.hypot(position[0] - mouth[0], position[2] - mouth[2]) < candidate.hole * u
        ) {
          const a = angle(i),
            spin = sim.spinAt(i);
          entry = {tick: ticks, bit: pose, position, angle: a, spin, ready: settled(a, spin)};
        }
      }
      if (!active && crossing('funnel', prev, position)) {
        fail('Marble returned across a physical gap');
        return;
      }
      const out = crossing(active, prev, position);
      if (out) contact(out);
      if (position[1] < 0 || !position.every(Number.isFinite)) fail('Marble escaped');
      if (ticks - lastLap > (counter ? 48 : 30) * hz) fail('Lap timeout');
    } else {
      const j = site(active),
        lever = active === 'A' || active === 'B';
      const passage = c.pass(active, token, input, lever ? (pose >> j) & 1 : null);
      if (lever) pose = (pose & ~(1 << j)) | (passage.state << j);
      position = c.port(active, passage.output).position;
      contact(passage.output);
    }
  }
  function snapshot() {
    const mechanisms =
      sim?.mechanisms ??
      dynamic.map(({id, position}, i) => ({
        id,
        position,
        rotation: [0, 0, Math.sin(angle(i) / 2), Math.cos(angle(i) / 2)],
      }));
    return {
      current: {...token, position, time: sim?.time ?? ticks, component: active, laps, mechanisms},
      bit: pose,
      laps,
      status,
      reason,
    };
  }
  return {
    exp,
    events,
    snapshot,
    step(n = sim ? Math.round(hz / 60) : 1) {
      if (!Number.isSafeInteger(n) || n < 0) throw Error('Invalid step count');
      for (let i = 0; i < n && status === 'running'; i++) advance();
      return snapshot();
    },
    dispose() {
      sim?.dispose();
    },
  };
}
