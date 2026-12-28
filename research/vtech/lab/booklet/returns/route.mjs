import {Circuit} from '../../../../../src/circuit.js';
import {ferry} from '../../../../../src/components/ferry.js';
import {curveTrack} from '../../../../../src/components/curve-track.js';
import {straightTrack} from '../../../../../src/components/straight-track.js';
import {ramp} from '../../../../../src/components/ramp.js';
import {add, yawVector} from '../../../../../src/geometry/transforms.js';
import {bevel} from '../loop/assembly.mjs';
import {describeParts} from '../m08/assembly.mjs';

// Each port determines the pose of the next part. The same compiled
// circuit supplies the visual meshes, solver bodies and semantic sockets.
export function routeBuilder(id, from, yaw, bend) {
  const instances = [],
    connections = [];
  let position = from;
  function append(name, def) {
    const last = instances.at(-1),
      node = def.instantiate(id + '-' + name, {position, yaw});
    if (last)
      connections.push({from: {component: last.id, port: 'out'}, to: {component: node.id, port: 'in'}});
    instances.push(node);
    position = add(position, yawVector(def.ports.out.position, yaw));
  }
  return {
    get x() {
      return position[0];
    },
    get y() {
      return position[1];
    },
    get z() {
      return position[2];
    },
    straight(name, length) {
      append(name, straightTrack({length}));
    },
    descend(name, length, drop) {
      append(name, ramp({length, drop}));
    },
    turn(i, sign, radius = bend) {
      append('turn' + i, curveTrack({radius, turn: 90 * sign}));
      yaw -= (sign * Math.PI) / 2;
    },
    lift(count) {
      const wheel = ferry(),
        seam = bevel();
      for (let i = 1; i <= count; i++) {
        if (i > 1) append('seam' + (i - 1), seam);
        append('lift' + i, wheel);
      }
    },
    finish(to) {
      if (position.some((v, i) => Math.abs(v - to[i]) > 1e-8))
        throw Error('Mismatched ' + id + ' return ' + position + ' → ' + to);
      return {...describeParts(new Circuit(instances, {connections})), entry: from};
    },
  };
}
