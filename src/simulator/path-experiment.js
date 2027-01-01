// A single, ordered path of placed Components, optionally closed into a loop.
// Fixtures use unscaled local coordinates. Observers use scaled world frames.
import {Component} from '../component.js';
import {Composition} from '../composition.js';
import {Circuit} from '../circuit.js';
import {outletPlane} from './physical-observer.js';
import {add, yawVector} from '../geometry/transforms.js';

function sockets(instance) {
  const {id, inputs, outputs, fixture} = Component.describe(instance);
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
  const lateral = [-normal[2], 0, normal[0]];
  const project = (p, axis) => p.reduce((s,v,i) => s + (v - position[i]) * axis[i], 0);
  const halfWidth = (width / 2 - radius + .001) * circuit.scale;
  const minHeight = radius * circuit.scale / 3, maxHeight = wallHeight * circuit.scale;
  return {
    id, output, allowMissedPlane,
    end: position.map((v,i) => v + up[i] * radius * circuit.scale),
    crosses: (a,b) => distance(a) < 0 && distance(b) >= 0,
    inside(p) {
      const height = project(p, up);
      return Math.abs(project(p, lateral)) <= halfWidth && height > minHeight && height < maxHeight;
    },
  };
}

export function makePathExperiment(entry, instances, {scale = 1, speed = 1, composition} = {}) {
  if (!instances.length) throw Error('Expected a nonempty path');
  const path = instances.map(sockets);
  const connections = (entry.closed ? path : path.slice(0, -1)).map(({id, output}, i) => {
    const next = path[(i + 1) % path.length];
    return {from: {component: id, port: output}, to: {component: next.id, port: next.input}};
  });
  const circuit = new Circuit(instances, {
    scale, speed, connections, composition: composition ?? Composition.fromInstances(entry.label, instances),
  });
  const instance = instances[0], marble = admit(instance, path[0], .011);
  const gates = instances.map((part,i) => aperture(circuit, part, path[i], marble.radius));
  const timeout = path[0].timeout * Math.sqrt(scale);
  let stage = 0, laps = 0, startedAt = 0;

  function observe(previous, current) {
    const gate = gates[stage];
    if (gate.crosses(previous.position, current.position)) {
      if (gate.inside(current.position)) {
        if (++stage === gates.length) {
          laps++;
          if (!entry.closed) return {status:'exited', output:gate.output, ...current};
          stage = 0;
        }
      } else if (!entry.closed && !gate.allowMissedPlane) {
        return {status:'escaped', output:null, ...current};
      }
    }
    current.laps = laps;
    current.component = gates[stage].id;
    if (current.position[1] < -.25 * scale) return {status:'escaped', output:null, ...current};
    if (!entry.closed && current.time - startedAt >= timeout) return {status:'timeout', output:null, ...current};
    return null;
  }

  return {
    entry, instance, circuit, input: path[0].input, marble, end: gates.at(-1).end, observe,
    pathLabel: [...path.map(part => part.id), entry.closed ? instance.id : path.at(-1).output].join(' → '),
    resetObservation(time) { stage = 0; startedAt = time; },
    expectedDuration: instances.reduce((sum,i) => sum + i.component.expectedDuration, 0) / speed,
  };
}
