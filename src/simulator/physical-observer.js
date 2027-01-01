import {Component} from '../component.js';
import {multiply} from '../geometry/transforms.js';

export function outletPlane(circuit, id, name) {
  const {position, normal, up} = circuit.port(id, name);
  const distance = point => point.reduce((sum,v,i) => sum+(v-position[i])*normal[i], 0);
  return {name, position, normal, up, distance, next:circuit.next(id, name)};
}

// Resolve each named aperture just once, including the target of a crossing.
// Observation is passive. The physics backend alone moves the ball.
export function physicalObserver(circuit, initialComponent, {
  radius = .011, minHeight = radius / 3, closed = false, lapComponent = null,
  escapeBelow, onCross,
} = {}) {
  const {scale} = circuit;
  const exits = new Map();
  let bottom = Infinity;
  for (const instance of circuit.instances) {
    const {id, inputs, outputs} = Component.describe(instance);
    const ports = outputs.map(name => outletPlane(circuit, id, name));
    for (const name of inputs) bottom = Math.min(bottom, circuit.port(id,name).position[1]);
    for (const port of ports) bottom = Math.min(bottom, port.position[1]);
    exits.set(id, ports);
  }
  const floor = escapeBelow === undefined ? bottom - .1 * scale : escapeBelow * scale;
  let active = initialComponent, laps = 0, startedAt = 0;
  const observe = (previous, current) => {
    for (const {name, position, normal, distance, next} of exits.get(active)) {
      if (distance(previous.position) >= 0 || distance(current.position) < 0) continue;
      const [x,y,z] = current.position.map((v,i) => v-position[i]);
      if (Math.abs(z*normal[0]-x*normal[2]) > .022*scale || y < minHeight*scale || y > .06*scale) continue;
      onCross?.({from:active, output:name, to:next?.component ?? null, time:current.time});
      if (!next) return {status:'exited', output:name, component:active, ...current};
      if (active === lapComponent) laps++;
      active = next.component;
      break;
    }
    current.component = active;
    current.laps = laps;
    if (current.position[1] < floor) return {status:'escaped', output:null, ...current};
    if (!closed && current.time-startedAt > 30*Math.sqrt(scale)) return {status:'timeout',output:null,...current};
    return null;
  };
  observe.reset = time => { active = initialComponent; startedAt = time; };
  return observe;
}

// Hinge rotations arrive in world coordinates in both physical backends.
export function hingeObserver(circuit) {
  const hinges = new Map();
  for (const {id, rotation:q, hinge} of circuit.bodies()) {
    if (hinge) hinges.set(id, {owner:id.split('/')[0], inverse:[-q[0],-q[1],-q[2],q[3]], axis:hinge.axis});
  }
  return mechanisms => Object.fromEntries((mechanisms ?? []).map(({id, rotation}) => {
    const {owner, inverse, axis} = hinges.get(id);
    const local = multiply(inverse, rotation);
    const projection = axis.reduce((sum,v,i) => sum+v*local[i], 0);
    return [owner, projection>0 ? 'right' : 'left'];
  }));
}
