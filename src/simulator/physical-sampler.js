import {Component} from '../component.js';
import {gpuClient} from '../backends/gpu.js';
import {experimentScene} from './catalog.js';

// Both adapters yield world-space samples. Neither decides which port was crossed.
export async function openSampler(experiment, mode, client) {
  const {circuit} = experiment;
  if (!circuit.physicalSupported)
    throw Error('This lattice prototype supports semantic execution only; its physical mechanism is not implemented');
  const steps = circuit.instances.reduce((n, part) => Math.max(n, Component.describe(part).subdivisions), 1);
  const timestep = Math.sqrt(circuit.scale) / (60 * steps);
  if (mode === 'cpu') return cpu(experiment, timestep, steps);
  if (mode === 'gpu') return gpu(experiment, timestep, steps, client ?? gpuClient());
  throw Error('Unknown execution mode');
}

async function cpu({circuit, marble}, timestep, steps) {
  const {physicalWorld} = await import('../backends/physical.js');
  const world = await physicalWorld(circuit, {timestep});
  try {
    world.addMarble(marble);
    return {
      initial: world.snapshot(marble.id),
      advance() {
        const samples = [];
        for (let i = 0; i < steps; i++) {
          world.step();
          samples.push(world.snapshot(marble.id));
        }
        return samples;
      },
      release: () => world.releaseMarble(marble.id, marble.position, marble.velocity),
      dispose: () => world.dispose(),
    };
  } catch (error) {
    world.dispose();
    throw error;
  }
}

async function gpu(experiment, timestep, steps, client) {
  await client.health();
  const scene = experimentScene(experiment, timestep);
  const fixture = scene.bodies.find(body => body.id === experiment.marble.id && body.shape.kind === 'sphere');
  const world = await client.create(scene);
  // Preserve the four GPU samples per frame and always include the final tick.
  const sampleEvery = steps % 4 === 0 ? steps / 4 : 1;
  const sample = ({bodies, time, mechanisms}) => ({...bodies[0], time, mechanisms});
  return {
    initial: sample(world.initial),
    advance: async () => (await world.advance(steps, {sampleEvery})).map(sample),
    release: async () => sample(await world.releaseMarble(fixture.id, fixture.position, fixture.velocity)),
    dispose: () => world.dispose(),
  };
}
