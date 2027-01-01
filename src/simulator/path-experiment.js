// A single, ordered path of placed Components, optionally closed into a loop.
// Fixtures use unscaled local coordinates. Observers use scaled world frames.
import {Composition} from '../composition.js';
import {Circuit} from '../circuit.js';
import {sockets, pathFixture} from '../fixture.js';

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
  const fixture = pathFixture(circuit, instances, path, entry.closed);
  return {
    ...fixture,
    get boundary() { return circuit.contract({single: true}); },
    entry, instance: instances[0], circuit, input: path[0].input,
    pathLabel: [...path.map(part => part.id), entry.closed ? instances[0].id : path.at(-1).output].join(' → '),
    expectedDuration: instances.reduce((sum,i) => sum + i.component.expectedDuration, 0) / speed,
  };
}
