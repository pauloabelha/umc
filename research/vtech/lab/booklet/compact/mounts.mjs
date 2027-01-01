import {Component} from '../../../../../src/component.js';
import {pillars} from '../../../../../src/construction.js';
import {colors, STOCK} from '../../catalog.mjs';
import {multiply} from '../../../../../src/geometry/transforms.js';

// Seats are separate, passive fixture hypotheses. A seat never buys a
// full cube of height. The vertical datum is the base under the towers.
function solid(name, transition, size, color, source, cubePitch, partId) {
  return new Component({
    name,
    stockProfile: name,
    presentation: {transport: {source: 'research/vtech/lab/booklet/compact/mounts.mjs', transition}},
    optimization: {structure: true},
    ports: {},
    expectedDuration: 0,
    evidence: {
      source,
      scope: 'Fixed support. Check footing, load, connector fit and overturning on the actual model.',
      dimensions: {size, cubePitch, ...(partId ? {partId} : {})},
    },
    semantic() {
      throw Error('No transport through a support');
    },
    physical(id) {
      return {
        bodies: [
          {
            id: id + '/block',
            motion: 'fixed',
            shape: {kind: 'box', size},
            position: [0, 0, 0],
            rotation: [0, 0, 0, 1],
            color,
            friction: 0.2,
            restitution: 0,
          },
        ],
      };
    },
  });
}
const kit = {cubes: ['B-01', 'B-02', 'B-03', 'B-05']};

export function buildMounts(p, level, lift) {
  const instances = [],
    supports = [],
    floor = level - 0.005 - p;
  const defs = kit.cubes.map((id) => {
    const {color, source} = STOCK[id];
    return solid(
      'Support cube',
      'Hold the next level. No marbles enter or leave.',
      [p, p, p], colors[color], id + ' support envelope · ' + source, p, id,
    );
  });
  const positions = new Set();
  let seats = 0;
  function tower(parts, x, z, n) {
    const footing = {id: parts[0], size: [1, 1, 1], feet: [[0, 0, 0]]};
    for (const {cell, kind} of pillars(
      kit,
      footing,
      [x, n, z],
      0,
      (i) => kit.cubes[(n - 1 - i) % kit.cubes.length],
    )) {
      const col = kit.cubes.indexOf(kind);
      const i = cell[1];
      const position = [x * p, floor + (i + 0.5) * p, z * p];
      const id = 'support-' + (supports.length + 1);
      const key = [x, i, z].join(',');
      if (positions.has(key)) throw Error('Double support ' + key);
      positions.add(key);
      instances.push(defs[col].instantiate(id, {position}));
      supports.push({id, kind, cell, parts});
    }
  }
  function seat(x, z, base, top, width, depth) {
    if (top <= base || top - base >= p) throw Error('Invalid fixture rise');
    instances.push(
      solid(
        'Mounting seat',
        'Seat the part on its support. No marbles enter or leave.',
        [width, top - base, depth],
        '#50677a',
        'Custom mounting seat',
        p,
      ).instantiate('seat-' + ++seats, {position: [x, (base + top) / 2, z]}),
    );
  }
  const ledge = level - 0.005;
  for (const side of [-1, 1]) {
    tower(['A', 'funnel'], side, 0, 1);
    seat(side * 0.036, 0, ledge, 0.162, 0.008, 0.045);
    tower(['merge'], side, 3, 1);
    seat(side * 0.076, 3 * p, ledge, level, 0.012, 0.012);
  }
  tower(['merge'], 0, 5, 1);
  seat(0, 5 * p, ledge, level, 0.012, 0.012);
  // One ground-mounted drive. Meet the lower edge of the fixed plate.
  const support = lift.component.physical(lift.id).bodies.find((b) => b.id.endsWith('/retainer'));
  const {
    position,
    rotation: q,
    shape: {size},
  } = support;
  const rotate = multiply(multiply(q, [0, -size[1] / 2, -size[2] / 2, 0]), [-q[0], -q[1], -q[2], q[3]]);
  seat(0, lift.position[2] + position[0], floor, lift.position[1] + position[1] + rotate[1], 2 * p, p);
  tower(['bend1'], 1, 13, 4);
  tower(['bend2'], 3, 13, 4);
  for (let i = 1; i <= 4; i++) tower(['level' + i], 4, 12 - 2 * i, 4);
  tower(['back', 'bend3'], 4, 2, 3);
  tower(['bend3'], 3, 0, 3);
  tower(['return'], 2, -1, 3);
  // The central funnel meets the two cheek tops. Touch the underside
  // at their inner edge, outside both the throat and the free rocker.
  const inner = 0.0183;
  const contact = 0.219 + ((level + 2 * p - 0.219) * (inner - 0.0132)) / (p - 0.0132);
  for (const sign of [-1, 1]) seat(0, sign * 0.0204, 0.2136, contact, 0.035, 0.0042);
  return {instances, supports, floor};
}
