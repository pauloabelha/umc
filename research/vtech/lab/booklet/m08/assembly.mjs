import {Component} from '../../../../../src/component.js';
import {modelGeometry as g, rockerBoxes, receiverPoints, receiverSurface} from './dynamics.mjs';
import {candidate, funnelSurface} from './ripple.mjs';
import {flipPose} from '../rocker-net.mjs';
export const u = 0.06;
export const metres = (p) => p.map((x) => x * u);
const identity = [0, 0, 0, 1];
const port = (direction, position, normal) => ({
  direction,
  position,
  normal,
  up: normal[1] ? [0, 0, 1] : [0, 1, 0],
});
const transfer = ({marble}) => ({marble, output: 'out'});

export function funnel({rim, top, ...p} = candidate, extraPorts = {}) {
  return new Component({
    name: 'M-08 funnel',
    stockProfile: 'M-08 funnel',
    presentation: {
      transport: {
        source: 'research/vtech/lab/booklet/m08/assembly.mjs',
        transition: 'Guide an arrival to the common neck.',
      },
    },
    optimization: {transparent: true},
    elevation: 'fall',
    expectedDuration: 1,
    ports: {
      ...extraPorts,
      drop: port('input', metres(g.entry), [0, 1, 0]),
      left: port('input', metres([-rim, top, 0]), [-1, 0, 0]),
      right: port('input', metres([rim, top, 0]), [1, 0, 0]),
      out: port('output', metres([0, p.bottom - p.neck, 0]), [0, -1, 0]),
    },
    evidence: {source: 'm08/ripple.mjs#funnelSurface', scope: 'Unmeasured drop bowl and neck'},
    semantic: transfer,
    physical(id) {
      return {bodies: [surface(id + '/bowl', funnelSurface({...p, rim, top}), '#78ac4e')]};
    },
  });
}
function surface(id, mesh, color) {
  return {
    id,
    motion: 'fixed',
    position: [0, 0, 0],
    rotation: identity,
    shape: {kind: 'trimesh', vertices: metres(mesh.vertices), indices: mesh.indices},
    friction: 0.23,
    restitution: 0,
    color,
  };
}
export function bitModule(bit, neck = candidate.bottom - candidate.neck) {
  if (bit !== 0 && bit !== 1) throw Error('Invalid M-08 pose');
  return new Component({
    name: 'M-08 Bit',
    stockProfile: 'M-08 Bit',
    probe: {binary: true, materialIndependent: true},
    elevation: 'fall',
    expectedDuration: 1,
    initialState: bit,
    ports: {
      in: port('input', metres([0, neck, 0]), [0, 1, 0]),
      left: port('output', metres(receiverPoints(-1).at(-1)), [0, 0, 1]),
      right: port('output', metres(receiverPoints(1).at(-1)), [0, 0, 1]),
    },
    evidence: {source: 'm08/dynamics.mjs#installRocker', scope: 'Rapier contact model, unmeasured'},
    semantic({state, marble}) {
      const next = flipPose(state);
      return {marble, state: next, output: next ? 'right' : 'left'};
    },
    physical(id) {
      const box = (center, half) => ({
        position: metres(center),
        shape: {kind: 'box', size: metres(half).map((x) => 2 * x)},
        rotation: identity,
      });
      const a = ((bit ? -1 : 1) * g.angle) / 2;
      const bodies = [
        {
          id: id + '/rocker',
          motion: 'dynamic',
          position: metres(g.pivot),
          rotation: [0, 0, Math.sin(a), Math.cos(a)],
          color: '#7bae3f',
          shape: {kind: 'compound', children: rockerBoxes(g).map((b) => box(b.center, b.half))},
        },
      ];
      for (const s of [-1, 1]) {
        bodies.push({
          ...box([0, 3.13, s * 0.34], [1.12, 0.43, 0.035]),
          id: id + '/cheek' + s,
          motion: 'fixed',
          friction: 0.2,
          restitution: 0,
          color: '#edb629',
        });
        bodies.push(surface(id + '/rail' + s, receiverSurface(receiverPoints(s)), '#2776b8'));
      }
      return {bodies};
    },
  });
}

// The carry/borrow observation plane lies at the rail tip, inside the
// receiving rim. A queued transfer is semantic. Successful capture still
// requires an actual neck crossing in the dynamics.
export function captureBowl(low, high, side) {
  if (low.yaw || high.yaw || ![0, 1].includes(side)) throw Error('Unsupported capture orientation');
  const output = side ? 'right' : 'left';
  const mouth = low.component.ports[output].position.map((x, i) => x + low.position[i] - high.position[i]);
  if (Math.hypot(mouth[0], mouth[2]) >= candidate.rim * u) throw Error('Exit misses receiving rim');
  const bowl = funnel(candidate, {carry: port('input', mouth, [0, 0, -1])}).instantiate(high.id + '-bowl', {
    position: high.position,
  });
  const connections = [
    {from: {component: low.id, port: output}, to: {component: bowl.id, port: 'carry'}},
    {from: {component: bowl.id, port: 'out'}, to: {component: high.id, port: 'in'}},
  ];
  return {bowl, connections};
}

export function describeParts(circuit) {
  const bodies = circuit.bodies().map((b) => ({...b, owner: b.id.split('/')[0]}));
  const parts = circuit.instances.map(({id, component}) => ({
    id,
    kind: component.name,
    ports: Object.fromEntries(Object.keys(component.ports).map((k) => [k, circuit.port(id, k).position])),
  }));
  return {bodies, parts, connections: circuit.connections, circuit};
}
