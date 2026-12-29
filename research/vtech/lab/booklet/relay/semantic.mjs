// One active contact per tick, as in MarbleRelay.tick. Passive joins take
// no time here. The independent kit expansion runs full recursive rounds.
import {roomEdges, roomParts} from '../../../papers/umc-course/engine/room-topology.mjs';
import {flipPose} from '../rocker-net.mjs';
import {relayParts, relayEdges} from './wiring.mjs';

export function topology(single = false) {
  return single
    ? {parts: roomParts, edges: roomEdges.map(({from, to}) => [from, to]), home: 'B'}
    : {parts: relayParts, edges: relayEdges, home: 'B1'};
}

export function roomSession(pose, {priority = 'C', cut, single = false} = {}) {
  if (pose !== 0 && pose !== 1) throw Error('Invalid initial bit');
  const {parts, edges, home} = topology(single);
  const routes = new Map(edges);
  const nodes = new Map(parts.map((p) => [p.id, p]));
  const marbles = {B: home, C: null};
  const tokens = {B: {id: 'helper@direct-shared', material: 'B'}};
  const bits = Object.fromEntries(parts.filter((p) => p.role === 'phase lever').map((p) => [p.id, 1]));
  bits.D = pose;
  let requests = 0;
  const snapshot = (paths = [], contact = null) => {
    const exit = nodes.has(marbles.C) ? null : marbles.C;
    const ready = (!marbles.C || !!exit) && marbles.B === home;
    return {
      marbles: {...marbles},
      bits: {...bits},
      pose: bits.D,
      exit,
      ready,
      requests,
      paths,
      contact,
    };
  };

  function step(inlet, first = priority) {
    if (first !== 'C' && first !== 'B') throw Error('Unknown priority');
    const paths = [];
    function move(material, from) {
      const to = routes.get(from);
      if (!to || cut === from) throw Error('Disconnected output ' + from);
      paths.push({from, to, token: tokens[material]});
      marbles[material] = to.split('.')[0];
    }
    if (inlet != null) {
      if (!['S', 'L'].includes(inlet)) throw Error('Unknown inlet');
      if (nodes.has(marbles.C)) throw Error('Control still in flight');
      tokens.C = {id: 'control-' + ++requests, material: 'C'};
      move('C', inlet + '.out');
    } else if (snapshot().ready) throw Error('Choose an inlet');

    const both = nodes.get(marbles.B);
    if (marbles.C === marbles.B && both?.role === 'barrel') {
      for (const who of ['C', 'B']) move(who, both.id + '.out');
      return snapshot(paths, both.id);
    }
    // A lone marble in either tray has no enabled contact. Let the other move.
    for (const who of first === 'B' ? ['B', 'C'] : ['C', 'B']) {
      const part = nodes.get(marbles[who]);
      if (!part || part.role === 'barrel') continue;
      const {id, role, outputs} = part;
      let port;
      if (role === 'sorter') port = tokens[who].material === 'C' ? 'control' : 'helper';
      else if (role === 'data lever' || role === 'phase lever') {
        bits[id] = flipPose(bits[id]);
        port = outputs[bits[id]];
      } else throw Error('Unknown part ' + id);
      move(who, id + '.' + port);
      return snapshot(paths, id);
    }
    throw Error('No enabled contact');
  }
  return {step, snapshot};
}
