import {Component} from '../../../../../src/component.js';
import {Composition} from '../../../../../src/composition.js';
import {Circuit} from '../../../../../src/circuit.js';
import {straightTrack} from '../../../../../src/components/straight-track.js';
import {curveTrack} from '../../../../../src/components/curve-track.js';
import {dropTrack, proposedFall} from './drops.mjs';
import {add, yawVector} from '../../../../../src/geometry/transforms.js';
import {describeParts, funnel, bitModule, u} from '../m08/assembly.mjs';
import {candidate} from '../m08/ripple.mjs';
import {buildMounts} from './mounts.mjs';
import {cubeWheel} from './wheel.mjs';

const pitch = 0.06;
const port = (direction, position, normal) => ({direction, position, normal, up: [0, 1, 0]});

// A possible custom level join. The outer walls and two mirror decks
// converge until the inner divider ends, then share one exit chute.
function collector({length, width, friction, spread}) {
  const n = 48,
    H = 0.03,
    vertices = [],
    indices = [];
  for (const side of [-1, 1]) {
    const base = vertices.length / 3;
    for (let i = 0; i <= n; i++) {
      const t = i / n,
        s = t * t * (3 - 2 * t),
        d = spread * (1 - s),
        z = length * t;
      const w = (1 - s) * 0.0198 + s * width;
      const inner = Math.max(0, d - w),
        outer = d + w;
      vertices.push(side * inner, H, z, side * inner, 0, z, side * outer, 0, z, side * outer, H, z);
      if (!i) continue;
      for (let j = inner > 0 ? 0 : 1; j < 3; j++) {
        const a = base + (i - 1) * 4 + j,
          b = a + 4;
        if (side > 0) indices.push(a, b, a + 1, b, b + 1, a + 1);
        else indices.push(a, a + 1, b, b, a + 1, b + 1);
      }
    }
  }
  return new Component({
    name: 'Y collector',
    stockProfile: 'Y collector',
    presentation: {
      transport: {
        source: 'research/vtech/lab/booklet/compact/assembly.mjs',
        transition: 'Either inlet leads to the same level outlet. The marble keeps its identity and material. The guide retains no record of the inlet.',
      },
    },
    optimization: {transparent: true},
    expectedDuration: 1,
    ports: {
      left: port('input', [-spread, 0, 0], [0, 0, -1]),
      right: port('input', [spread, 0, 0], [0, 0, -1]),
      out: port('output', [0, 0, length], [0, 0, 1]),
    },
    evidence: {
      source: 'New proposed guide',
      dimensions: {cubePitch: pitch, length, width: 2 * width, spread, wallHeight: H},
      scope: 'A custom level Y. Test capture and support in hardware.',
    },
    semantic({marble, input}) {
      if (!['left', 'right'].includes(input)) throw Error('Invalid collector inlet');
      return {output: 'out', marble};
    },
    physical(id) {
      return {
        bodies: [
          {
            id: id + '/guide',
            motion: 'fixed',
            position: [0, 0, 0],
            rotation: [0, 0, 0, 1],
            shape: {kind: 'trimesh', vertices, indices},
            friction,
            restitution: 0,
            color: '#f69d32',
          },
        ],
      };
    },
  });
}

function lippedBowl(pitch, lip, wall) {
  const original = funnel({...candidate, top: lip / u, rim: pitch / u});
  const ports = {...original.ports};
  delete ports.left;
  const vertices = [],
    indices = [];
  const angle = Math.asin(0.03 / pitch),
    sections = 48;
  for (let i = 0; i <= sections; i++) {
    const a = angle + ((2 * Math.PI - 2 * angle) * i) / sections;
    const x = pitch * Math.cos(a),
      z = pitch * Math.sin(a);
    vertices.push(x, lip, z, x, lip + wall, z);
    if (i) {
      const j = (i - 1) * 2;
      indices.push(j, j + 2, j + 1, j + 1, j + 2, j + 3);
    }
  }
  return new Component({
    ...original,
    ports,
    presentation: {
      ...original.presentation,
      transport: {
        source: 'research/vtech/lab/booklet/compact/assembly.mjs',
        transition: 'A drop from above or a return from the right descends through the neck to the Bit.',
        geometry: 'M-08 inlet bowl with a proposed retaining lip and one side opening.',
        limits:
          'The two-level fall includes the rocker and its receivers. Check the rim, neck and incoming speed.',
      },
    },
    evidence: {
      ...original.evidence,
      scope: 'Shallow M-08 intake with an experimental retaining lip.',
      dimensions: {cubePitch: pitch, wallHeight: wall, radius: pitch, lip},
    },
    physical(id) {
      const result = original.physical(id);
      if (wall)
        result.bodies.push({
          id: id + '/rim',
          motion: 'fixed',
          position: [0, 0, 0],
          rotation: [0, 0, 0, 1],
          shape: {kind: 'trimesh', vertices, indices},
          friction: 0.23,
          restitution: 0,
          color: '#78ac4e',
        });
      return result;
    },
  });
}
function track(c, mu, partId) {
  const dims = c.evidence.dimensions;
  return new Component({
    ...c,
    evidence: {...c.evidence, dimensions: {...dims, cubePitch: pitch, ...(partId && {partId})}},
    physical(id) {
      const p = c.physical(id);
      return {...p, bodies: p.bodies.map((b) => ({...b, friction: mu}))};
    },
  });
}

export function makeCompact({
  bit = 0,
  cut = false,
  disconnect = null,
  trackFriction = 0.18,
  width = 0.018,
  wall = 0.04,
  wheel = {},
  ...options
} = {}) {
  // These mounts, shaft and rail offsets fit one pitch and one topology.
  if (
    ![0, 1].includes(bit) ||
    ![width, wall, trackFriction].every(Number.isFinite) ||
    width <= 0.0108 ||
    width > 0.03 ||
    wall < 0 ||
    wall > pitch ||
    trackFriction < 0 ||
    Object.entries({pitch, span: 4, bend: 2, run: 1}).some(
      ([k, v]) => k in options && options[k] !== v,
    ) ||
    Object.keys(wheel).some((k) => k !== 'trim' && k !== 'clearance')
  )
    throw Error('Invalid compact parameters');
  const A = bitModule(bit).instantiate('A');
  const [spread, level, z] = A.component.ports.right.position;
  const lip = level + proposedFall * pitch;
  const drop = lippedBowl(pitch, lip, wall).instantiate('funnel');
  const merge = collector({length: 6 * pitch - z, width, friction: trackFriction, spread}).instantiate(
    'merge',
    {position: [0, level, z]},
  );
  const instances = [drop, A, merge],
    connections = [];
  const connect = (a, out, b, input = 'in') =>
    connections.push({from: {component: a.id, port: out}, to: {component: b.id, port: input}});
  connect(drop, 'out', A);
  for (const side of ['left', 'right']) connect(A, side, merge, side);
  let last = merge,
    yaw = -Math.PI / 2;
  const pos = () => add(last.position, yawVector(last.component.ports.out.position, last.yaw));
  const addPart = (name, c) => {
    const p = c.instantiate(name, {position: pos(), yaw});
    instances.push(p);
    connect(last, 'out', p);
    last = p;
  };
  addPart('lift', cubeWheel({pitch, trim: true, ...wheel}));
  const turn = track(curveTrack({radius: 2 * pitch, turn: -90}), trackFriction);
  const curve = (i) => {
    addPart('bend' + i, turn);
    yaw += Math.PI / 2;
  };
  const straight = (name, length) => {
    const span = length / pitch;
    const partId = Math.abs(span - 1) < 1e-8 ? 'T-06' : Math.abs(span - 2) < 1e-8 ? 'T-07' : null;
    if (!partId) throw Error('Unsupported level span');
    addPart(name, track(straightTrack({length}), trackFriction, partId));
  };
  curve(1);
  curve(2);
  for (let i = 1; i <= 4; i++) straight('level' + i, 2 * pitch);
  addPart('back', track(dropTrack('T-08', pitch), trackFriction));
  curve(3);
  straight('return', pos()[0] - pitch);
  connect(last, 'out', drop, 'right');
  const remove = cut === true ? 'back' : cut;
  if (remove && !instances.some((i) => i.id === remove)) throw Error('Invalid cut');
  if (disconnect && !connections.some(({from}) => from.component + '.' + from.port === disconnect))
    throw Error('No such wire');
  const mounts = buildMounts(pitch, level, instances[3]);
  const kept = [...instances, ...mounts.instances].filter((i) => i.id !== remove);
  const composition = remove
    ? Composition.fromInstances('Open return', kept)
    : new Composition('Single wheel loop', [
        Composition.fromInstances('Bit A', [drop, A]),
        Composition.fromInstances('Common feed', [merge, instances[3]]),
        Composition.fromInstances('Upper return', instances.slice(4)),
        Composition.fromInstances('Supports', mounts.instances),
      ]);
  const circuit = new Circuit(kept, {
    composition,
    connections: connections.filter(
      (c) =>
        c.from.component !== remove &&
        c.to.component !== remove &&
        disconnect !== c.from.component + '.' + c.from.port,
    ),
  });
  if (!circuit.physicalSupported) throw Error('Invalid elevations');
  return {
    ...describeParts(circuit),
    counter: false,
    supports: mounts.supports,
    floor: mounts.floor,
    entry: drop.component.ports.drop.position,
  };
}
