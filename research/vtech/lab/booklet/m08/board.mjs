// The same M-08 leaf definition and placement are used for semantic
// observations and live dynamics. A free fall into B is a capture test.
import {Circuit} from '../../../../../src/circuit.js';
import {Composition} from '../../../../../src/composition.js';
import {bitModule, captureBowl, describeParts, metres} from './assembly.mjs';
import {modelGeometry as g, m08Dynamics} from './dynamics.mjs';
import {placement, rippleDynamics} from './ripple.mjs';
import {circuits} from '../../../papers/umc-course/primitives/two-bit.mjs';

export function board(kind, word) {
  const single = kind === 'bit',
    {offsets, carry} = single ? {offsets: [[0, 0, 0]]} : placement(kind);
  const bits = offsets.map((pos, i) =>
    bitModule((word >> i) & 1, i ? undefined : g.entry[1]).instantiate(i ? 'B' : 'A', {
      position: metres(pos),
    }),
  );
  const leaves = [...bits],
    connections = [],
    groups = [Composition.leaf(bits[0])];
  if (!single) {
    const {bowl, connections: wires} = captureBowl(bits[0], bits[1], carry);
    connections.push(...wires);
    leaves.push(bowl);
    groups.push(Composition.fromInstances('High bit', [bowl, bits[1]]));
  }
  const circuit = new Circuit(leaves, {connections, composition: new Composition(kind, groups)});
  const exp = describeParts(circuit);
  const mechanisms = (angles) =>
    angles.map((a, i) => ({
      id: bits[i].id + '/rocker',
      rotation: [0, 0, Math.sin(a / 2), Math.cos(a / 2)],
    }));
  const entry = exp.parts[0].ports.in;
  function observation(q, cross) {
    const position = cross ? exp.parts[cross.site].ports[cross.out ? 'right' : 'left'] : entry;
    return {position, mechanisms: mechanisms(Array.from(q, (b) => (b ? g.angle : -g.angle)))};
  }
  return {...exp, observation, mechanisms, entry};
}

export async function passage(kind, initial, exp = board(kind, initial)) {
  const single = kind === 'bit';
  const sim = single ? await m08Dynamics(initial) : await rippleDynamics(initial, kind);
  const word = () => (single ? sim.pose : sim.word);
  let started = 0,
    old = initial,
    exit = null,
    failure = '',
    count = 0;
  function drop() {
    if (!sim.ready || failure) throw Error('Not ready');
    old = word();
    started = sim.ticks;
    exit = null;
    sim.drop();
  }
  function step(n = 16) {
    for (let i = 0; i < n && !sim.ready && !failure; i++) {
      sim.step();
      if (sim.ready) {
        const event = sim.events.at(-1);
        const visits = single ? [{site: 0, ...event}] : event.crossings;
        // Check the actual contact order against independent, printed UMC
        // outlets. Neither this decoder nor the view can change a body.
        let cursor = 0,
          expected = old;
        for (const {site, out} of visits) {
          if (cursor !== 2 * site || out === ((expected >> site) & 1)) failure = 'Unexpected outlet';
          expected ^= 1 << site;
          cursor = single ? -2 : circuits[kind].wire[3 * site + out];
        }
        if (cursor >= 0 || word() !== expected) failure = 'Incomplete passage';
        exit = cursor;
        if (!failure) count++;
      } else if (sim.ticks - started >= 6500) failure = 'Receiver timeout';
    }
    return snapshot();
  }
  function snapshot() {
    const waiting = sim.ready && count === 0;
    const current = {
      position: sim.ball ? metres(sim.ball) : waiting ? exp.entry : null,
      time: sim.ticks / 960,
      mechanisms: exp.mechanisms(single ? [sim.angle] : sim.angles),
    };
    return {
      current,
      bit: word(),
      out: single ? sim.exit?.out : sim.crossings.at(-1)?.out,
      exit,
      laps: count,
      reason: failure,
      status: failure ? 'failed' : sim.ready ? 'ready' : 'running',
    };
  }
  return {
    exp,
    step,
    drop,
    snapshot,
    get events() {
      return sim.events;
    },
    dispose: () => sim.dispose(),
  };
}
