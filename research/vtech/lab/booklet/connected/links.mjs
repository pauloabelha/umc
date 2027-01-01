import {Component} from '../../../../../src/component.js';
import {Circuit} from '../../../../../src/circuit.js';
import {curveTrack} from '../../../../../src/components/curve-track.js';
import {straightTrack} from '../../../../../src/components/straight-track.js';
import {ramp} from '../../../../../src/components/ramp.js';
import {yawVector, add} from '../../../../../src/geometry/transforms.js';
import {describeParts} from '../m08/assembly.mjs';
import {cubeWheel} from '../compact/wheel.mjs';
import {trimInlet, collar} from '../compact-room/trim.mjs';
import {confluence} from '../joint-room/confluence.mjs';

const wheel = trimInlet(cubeWheel({trim: true}));
// The B-01 control bed projects 0.752 mm beyond its nominal socket.
// Relieve only the mating end of the new track, retaining the socket
// on the centreline. No floating spans or discontinuous transport.
function mateControl(track) {
  return new Component({
    ...track,
    physical(id) {
      const p = track.physical(id),
        tip = 0.00076;
      for (const b of p.bodies) {
        if (b.id.endsWith('/floor')) {
          b.position[0] += tip / 2;
          b.shape.size[0] -= tip;
        } else if (b.shape.kind === 'trimesh') {
          const v = b.shape.vertices;
          for (let i = 0; i < v.length; i += 3) if (v[i] === 0) v[i] = tip;
        }
      }
      return p;
    },
  });
}
export function path(
  id,
  from,
  to,
  start,
  end,
  {radius = 0.105, tail = 0.005, lead = 0.49, loop = 0.83, elbow = 0.137, last = 0.135, rf = false, rfRaise=0, rfEndDrop=0, rfEndRamp=0, rfShift=0, rfShiftRadius=.135} = {},
) {
  let at = start,
    yaw = -Math.PI / 2;
  const instances = [],
    connections = [];
  function put(name, part) {
    const prev = instances.at(-1);
    const inst = part.instantiate(id + '-' + name, {position: at, yaw});
    instances.push(inst);
    if (prev)
      connections.push({from: {component: prev.id, port: 'out'}, to: {component: inst.id, port: 'in'}});
    at = add(at, yawVector(part.ports.out.position, yaw));
  }
  const run = (name, length, drop = 0) => {
    if (length < 1e-8) throw Error('Negative span ' + id + '/' + name + ' ' + length);
    const track = drop ? ramp({length, drop}) : straightTrack({length});
    put(name, name === 'lead' ? mateControl(track) : track);
  };
  let turns = 0;
  function turn(dir, r = radius) {
    put('bend' + ++turns, curveTrack({radius: r, turn: dir * 90}));
    yaw -= (dir * Math.PI) / 2;
  }
  if (end[1] < at[1] && !rf) {
    run('lead', end[2] - at[2], at[1] - end[1]);
  } else {
    if (from.endsWith('Lexit')) {
      turn(-1, elbow);
      turn(1, elbow);
    } else {
      run('lead', to.endsWith('.S') ? lead : loop);
      if(rfShift){turn(rfShift,rfShiftRadius);turn(-rfShift,rfShiftRadius);}
    }
    const count = Math.max(0, Math.ceil((end[1] + (rf ? tail : 0) - at[1]) / wheel.ports.out.position[1]))+rfRaise;
    for (let i = 1; i <= count; i++) put('lift' + i, wheel);
    const fall = at[1] - end[1] - tail;
    if (to.endsWith('.S')) {
      const side=rf && end[0]<at[0] ? 1 : -1;
      turn(side);
      run('bridge', Math.abs(end[0] - at[0]) - radius, fall-rfEndDrop);
      turn(side);
      const length=at[2]-end[2]-.06;
      if(rfEndRamp){run('end-high',length-rfEndRamp);run('end-down',rfEndRamp,rfEndDrop);}else run('end',length);
    } else if (from.endsWith('Lexit') || rf && end[0]>at[0]) {
      turn(-1);
      run('cross', end[0] - at[0] - 2 * radius - 0.06);
      turn(-1);
      run('end', at[2] - end[2] - radius, fall);
      turn(1);
    } else {
      turn(1);
      run('bridge', at[0] - end[0] + 0.06 + last - radius, fall);
      turn(1);
      run('end', at[2] - end[2] - last);
      turn(1, last);
    }
    put('collar', collar({drop: tail, offset: 0, allowance: to.endsWith('.S') ? 0.0007 : 0.0005}));
  }
  if (Math.hypot(...at.map((v, i) => v - end[i])) > 1e-8)
    throw Error('Link mismatch ' + id + ' ' + at + ' ' + end);
  const circuit = new Circuit(instances, {connections});
  return {id, from, to, exp: describeParts(circuit)};
}
export function linksFor(component, rooms, options = {}) {
  const ports = new Map(
    rooms.flatMap((r) => Object.entries(r.ports).map(([name, p]) => [r.id + '.' + name, p])),
  );
  const wires = component.wires.filter(
    (w) => !w.to.startsWith(component.id + '.') && !w.from.startsWith(component.id + '.'),
  );
  const junction = component.children.find((child) => !rooms.some((r) => r.id === child.id));
  const {id, inputs} = junction;
  const [left, right] = inputs.map((name) =>
    ports.get(wires.find((w) => w.to === id + '.' + name).from),
  );
  const span = right[0] - left[0],
    z = 1.5;
  const position = [left[0] + span / 2, left[1] - 0.02, z];
  const joinDef = confluence({span, length: 1.54, drop: 0.045, trim: false, reverse: true});
  // Name the two symmetric approaches in increasing world X.
  const instance = joinDef.instantiate(id, {position, yaw: -Math.PI / 2});
  const circuit = new Circuit([instance]);
  const join = {id: instance.id, exp: describeParts(circuit)};
  for (const name of inputs) ports.set(id + '.' + name, circuit.port(id, name).position);
  const links = wires.map(({from, to}) =>
    path('wire-' + from.replace('.', '-'), from, to, ports.get(from), ports.get(to), options),
  );
  return {links: [...links, join], join};
}
