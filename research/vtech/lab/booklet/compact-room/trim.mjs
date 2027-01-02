// Experimental miter at the wheel's tilted entrance. Cut only the inlet's
// three fixed cuboids, at the common mating plane. Preserve the channel
// datum, pocket geometry, outlet, material and shaft motion.
import {Component} from '../../../../../src/component.js';
import {boxes} from '../loop/dynamics.mjs';

// T-17 has a sloping final rail with a 0.025-cell longitudinal
// allowance. Shorten the receiving floor only by its projected overhang.
export function trimCatch(c) {
  const tip = 0.00001 + (0.04 * (0.025 * 0.75 + 0.07 * 0.09)) / (2 * Math.hypot(0.75, 0.09));
  return new Component({
    ...c,
    physical(id) {
      const p = c.physical(id),
        floor = p.bodies.find((b) => b.id.endsWith('/floor'));
      floor.position[0] += tip / 2;
      floor.shape.size[0] -= tip;
      return p;
    },
  });
}
export function trimInlet(c) {
  return new Component({
    ...c,
    physical(id) {
      const p = c.physical(id);
      for (const b of p.bodies) {
        if (!b.id.startsWith(id + '/in-')) continue;
        const mesh = boxes([b]);
        for (let i = 0; i < mesh.vertices.length; i += 3)
          mesh.vertices[i] = Math.max(0, mesh.vertices[i]);
        if (b.id.endsWith('/in-floor')) b.casing = p.visuals[0];
        b.shape = {...mesh, kind: 'trimesh'};
        b.position = [0, 0, 0];
        b.rotation = [0, 0, 0, 1];
      }
      return p;
    },
  });
}

// Last pitch in a compact return. 60 mm wide return meets a 35 mm wide
// collector tongue. Keep the outside wall continuous and bring the inside
// wall and channel bed to the exact terminal frame. This is a custom seam.
export function collar({length = 0.06, drop, offset, allowance = 0.0005}) {
  if (!(drop >= 0 && drop < 0.012 && Math.abs(offset) <= 0.0125001)) throw Error('Bad terminal fit');
  const vertices = [],
    indices = [],
    path = [];
  for (let i = 0; i <= 12; i++) {
    const t = i / 12,
      f = t * t * (3 - 2 * t),
      h = 0.03 - 0.0125 * f,
      z = offset * f,
      x = length * t,
      y = -drop * f;
    path.push([x, y, z]);
    for (const [from, up] of [
      [-h - 0.005, -0.005],
      [h + 0.005, -0.005],
      [h + 0.005, 0.04],
      [h, 0.04],
      [h, 0],
      [-h, 0],
      [-h, 0.04],
      [-h - 0.005, 0.04],
    ]) {
      // A T-08 arm falls 25 mm in 107 mm. Match its extended
      // wall plane, leaving a quarter mm of running clearance at the bed.
      const slope = 25 / 107;
      const yLocal = up === 0.04 ? 0.04 - 0.0175 * f : up;
      const miter = i === 12 ? yLocal * slope - allowance * Math.hypot(1, slope) : 0;
      vertices.push(x + miter, y + yLocal, z + from);
    }
    if (i)
      for (let j = 0; j < 8; j++) {
        const a = 8 * (i - 1) + j,
          b = 8 * (i - 1) + ((j + 1) % 8);
        indices.push(a, a + 8, b, b, a + 8, b + 8);
      }
  }
  const pin = (direction, position, sign) => ({
    direction,
    position,
    normal: [sign, 0, 0],
    up: [0, 1, 0],
  });
  const scope = 'Custom mating seam from 60 mm to 35 mm. Clearance, clips and footings remain open.';
  return new Component({
    name: 'Beveled seam',
    stockProfile: 'Beveled seam',
    presentation: {
      transport: {
        source: 'research/vtech/lab/booklet/compact-room/trim.mjs',
        transition: 'Pass the marble from the 60 mm return to the 35 mm collector.',
        limits: scope,
      },
    },
    optimization: {transparent: true},
    ports: {in: pin('input', path[0], -1), out: pin('output', path.at(-1), 1)},
    expectedDuration: 1,
    elevation: drop > 1e-9 ? 'fall' : 'level',
    semantic: ({marble}) => ({marble, output: 'out'}),
    evidence: {
      source: 'Proposed return adapter',
      scope,
      path,
      dimensions: {length, drop, offset, cubePitch: 0.06},
    },
    physical: (id) => ({
      bodies: [
        {
          id: id + '/collar',
          position: [0, 0, 0],
          rotation: [0, 0, 0, 1],
          shape: {kind: 'trimesh', vertices, indices},
          motion: 'fixed',
          color: '#e7aa41',
          friction: 0.18,
          restitution: 0,
        },
      ],
    }),
  });
}


// The existing B-01 modeled bed projects past its nominal frame. Relieve
// only the receiving channel inlet, not its declared socket. This is an
// explicit candidate seam modification, not a stock connector claim.
export function relieveTrackInlet(track, tip = .00076) {
  if(!Number.isFinite(tip)||tip<0||tip>=track.ports.out.position[0])
    throw Error('Invalid inlet relief');
  return new Component({
    ...track,
    physical(id) {
      const p=track.physical(id);
      for(const b of p.bodies){
        if(b.id.endsWith('/floor')){
          b.position[0]+=tip/2;
          b.shape.size[0]-=tip;
        }else if(b.shape.kind==='trimesh'){
          const v=b.shape.vertices;
          for(let i=0;i<v.length;i+=3)if(v[i]===0)v[i]=tip;
        }
      }
      return p;
    },
  });
}
