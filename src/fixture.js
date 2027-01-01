import {describe} from './reflection.js';
import {add, yawVector} from './geometry/transforms.js';

export function outletPlane(circuit, id, name) {
  const {position, normal, up} = circuit.port(id, name);
  const distance = point => point.reduce((sum,v,i) => sum+(v-position[i])*normal[i], 0);
  return {name, position, normal, up, distance, next:circuit.next(id, name)};
}

export function sockets(instance) {
  const {id, inputs, outputs, fixture} = describe(instance);
  if (inputs.length !== 1 || outputs.length !== 1) throw Error('Expected one inlet and outlet at ' + id);
  if (!fixture) throw Error('Missing physical fixture at ' + id);
  const {point, speed = 0, clearance = .002, timeout = 8, allowMissedPlane = false} = fixture;
  if (!Array.isArray(point) || point.length !== 3 || !point.every(Number.isFinite) ||
      ![speed, clearance, timeout].every(Number.isFinite) || speed < 0 || clearance < 0 ||
      timeout <= 0 || typeof allowMissedPlane !== 'boolean')
    throw Error('Invalid physical fixture at ' + id);
  return {id, input: inputs[0], output: outputs[0], point, speed, clearance, timeout, allowMissedPlane};
}

function admit(instance, {input, point, speed, clearance}, radius) {
  const {normal, up} = instance.component.ports[input];
  const local = point.map((v,i) => v + up[i] * (radius + clearance));
  const position = add(instance.position, yawVector(local, instance.yaw));
  const velocity = yawVector(normal, instance.yaw).map(v => -v * speed || 0);
  return {id: 'marble', position, radius, mass: .005, velocity};
}

// Compile the observer once. A crossing is measured and never forces a handoff.
function aperture(circuit, instance, {id, output, allowMissedPlane}, radius) {
  const {position, normal, up, distance} = outletPlane(circuit, id, output);
  const {width, wallHeight} = instance.component.evidence?.dimensions ?? {};
  if (![width, wallHeight].every(n => Number.isFinite(n) && n > 0))
    throw Error('Missing outlet dimensions at ' + id);
  // The outlet's up vector can be tilted relative to world gravity.
  const [x,y,z] = normal, [u,v,w] = up;
  const side = [y*w - z*v, z*u - x*w, x*v - y*u];
  const length = Math.hypot(...side);
  if (!Number.isFinite(length) || !length) throw Error('Invalid outlet frame at ' + id);
  const lateral = side.map(n => n / length);
  const project = (p, axis) => p.reduce((s,v,i) => s + (v - position[i]) * axis[i], 0);
  const halfWidth = (width / 2 - radius + .001) * circuit.scale;
  const minHeight = radius * circuit.scale / 3, maxHeight = wallHeight * circuit.scale;
  return {
    id, output, allowMissedPlane, height: position[1],
    end: position.map((v,i) => v + up[i] * radius * circuit.scale),
    crosses: (a,b) => distance(a) < 0 && distance(b) >= 0,
    inside(p) {
      const height = project(p, up);
      return Math.abs(project(p, lateral)) <= halfWidth && height > minHeight && height < maxHeight;
    },
  };
}

// The catalog and the component runtime observe the same apertures in the
// same coordinates. A circuit can contain several disjoint paths.
export function pathFixture(circuit, instances, path = instances.map(sockets), closed = false) {
  const {scale} = circuit;
  const instance = instances[0], marble = admit(instance, path[0], .011);
  const gates = instances.map((part,i) => aperture(circuit, part, path[i], marble.radius));
  const timeout = path[0].timeout * Math.sqrt(scale);
  // A descending guide can end below its placement. The ball's radius
  // does not change the escape threshold.
  const bottom = gates.reduce((y, gate, i) =>
    Math.min(y, gate.height, instances[i].position[1] * scale), Infinity);
  const floor = bottom - .25 * scale;
  let stage = 0, laps = 0, startedAt = 0;

  function observe(previous, current) {
    const gate = gates[stage];
    if (gate.crosses(previous.position, current.position)) {
      if (gate.inside(current.position)) {
        if (++stage === gates.length) {
          laps++;
          if (!closed) return {status:'exited', output:gate.output, ...current};
          stage = 0;
        }
      } else if (!closed && !gate.allowMissedPlane) {
        return {status:'escaped', output:null, ...current};
      }
    }
    current.laps = laps;
    current.component = gates[stage].id;
    if (current.position[1] < floor) return {status:'escaped', output:null, ...current};
    if (!closed && current.time - startedAt >= timeout) return {status:'timeout', output:null, ...current};
    return null;
  }

  return {
    marble, end: gates.at(-1).end, observe,
    resetObservation(time) { stage = 0; startedAt = time; },
  };
}
