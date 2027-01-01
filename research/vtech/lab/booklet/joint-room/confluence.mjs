// Experimental passive Y. All lengths in metres. The two branches are
// alternative returns of the same sphere. Concurrent admissions are excluded.
import {Component} from '../../../../../src/component.js';
import {TRACK_FRICTION} from '../../../../../src/materials.js';
import {smooth} from '../../../../../src/components/channel.js';

// The tilted T-17 exit floor projects just beyond its port (see trimCatch).
const tip = 0.00001 + (0.04 * (0.025 * 0.75 + 0.07 * 0.09)) / (2 * Math.hypot(0.75, 0.09));

export function confluence({
  span = 0.198,
  length = 0.6,
  drop = 0.06,
  lead = 0.18,
  trim = true,
  reverse = false,
  leftHeight = 0,
  rightBack = 0,
} = {}) {
  if (
    ![span, length, drop, lead, leftHeight, rightBack].every(Number.isFinite) ||
    !(span >= 0.062 && lead > tip && length >= lead + 0.25 && drop >= 0 && drop <= 0.13)
  )
    throw Error('Invalid Y dimensions');
  if (
    !(leftHeight >= 0 && rightBack >= 0) ||
    (trim && (leftHeight || rightBack)) ||
    (leftHeight && !drop)
  )
    throw Error('Asymmetric approaches require untrimmed, descending transport');
  const vertices = [],
    indices = [],
    paths = [];
  for (const side of [-1, 1]) {
    const path = [];
    let last;
    // Each half has a floor, outside wall and tapering inner divider.
    // After the join, the inner floor edges meet at z=0.
    function section(x, y, inner, outer, axis) {
      const i = vertices.length / 3;
      const wall = 0.04,
        skin = 0.005;
      const h = Math.min(1, inner / skin);
      const back = Math.max(0, inner - skin);
      const slice = [
        [back, -skin],
        [outer + skin, -skin],
        [outer + skin, wall],
        [outer, wall],
        [outer, 0],
        [inner, 0],
        [inner, wall * h],
        [back, wall * h],
      ];
      for (const [z, dy] of slice) vertices.push(x, y + dy, side * z);
      path.push([x, y, side * axis]);
      if (last) {
        const face = (a, b, c) => (side > 0 ? indices.push(a, b, c) : indices.push(a, c, b));
        for (let j = 0; j < (last.inner > 0 ? 8 : 5); j++) {
          const a = last.i + j,
            b = last.i + ((j + 1) % 8);
          face(a, a + 8, b);
          if (inner || j < 5 || j === 7) face(b, a + 8, b + 8);
        }
      }
      last = {i, inner};
    }
    const half = span / 2;
    section(
      trim ? tip : side < 0 ? 0 : -rightBack,
      side < 0 ? leftHeight : 0,
      half - 0.026,
      half + 0.026,
      half,
    );
    if (trim) path[0][0] = 0;
    // The 52 mm branches converge into a 32 mm throat, leaving
    // 5.2 mm on each side of a 21.6 mm sphere. The last three slices
    // flare back to the wheel's 60 mm receiving width.
    for (let i = 0; i <= 40; i++) {
      const t = i / 40;
      const remaining = 1 - smooth(Math.min(1, t / 0.875));
      const outer = 0.014 * smooth(Math.max(0, (t - 0.925) / 0.075)) + 0.016 + (half + 0.01) * remaining;
      const inner = Math.max(0, outer - 0.052);
      section(lead + (length - lead) * t, -drop * smooth(t), inner, outer, half * remaining);
    }
    paths.push(path);
  }
  const port = (position, output = false) => ({
    direction: output ? 'output' : 'input',
    position,
    normal: [output ? 1 : -1, 0, 0],
    up: [0, 1, 0],
  });
  return new Component({
    name: 'Passive Y',
    stockProfile: 'Passive Y',
    ports: {left: port(paths[reverse ? 1 : 0][0]), right: port(paths[reverse ? 0 : 1][0]), out: port([length, -drop, 0], true)},
    evidence: {
      source: 'Proposed two-rail return fixture for sorter or rocker outlets',
      scope: 'Custom two-inlet guide. No stock part, connector or support qualification.',
      dimensions: {length, drop, span, lead, trim, leftHeight, rightBack},
      paths,
    },
    elevation: drop ? 'fall' : 'level',
    expectedDuration: 1,
    semantic: ({marble}) => ({marble, output: 'out'}),
    physical: (id) => ({
      bodies: [
        {
          id: id + '/guide',
          motion: 'fixed',
          position: [0, 0, 0],
          rotation: [0, 0, 0, 1],
          shape: {kind: 'trimesh', vertices, indices},
          friction: TRACK_FRICTION,
          restitution: 0,
          color: '#258bd6',
        },
      ],
    }),
  });
}
