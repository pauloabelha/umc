import assert from 'node:assert/strict';
import test from 'node:test';
import {physicalWorld} from '../src/backends/physical.js';
import {multiply} from '../src/geometry/transforms.js';
import {makeExperiment} from '../src/simulator/catalog.js';

// Observe the upright divider in the gate's own coordinate system.
// The local gate is unrotated. Left is its negative x outlet.
function leverSide(rocker, snapshot) {
  const upright = rocker.shape.children.find(piece => piece.position[1] > 0);
  const q = snapshot.mechanisms.find(m => m.id === rocker.id).rotation;
  const inverse = [-q[0], -q[1], -q[2], q[3]];
  const [x] = multiply(multiply(q, [...upright.position, 0]), inverse);
  assert.ok(Math.abs(x) > .003, 'The upright has not reached a definite side');
  return x > 0 ? 'right' : 'left';
}

test('the marble exits on the side the lever moves to', async () => {
  for (const hz of [960, 1920]) for (const initialState of ['left', 'right']) {
    const e = makeExperiment({component:'t-gate', initialState, scale:1});
    const rocker = e.circuit.bodies().find(b => b.id === 'gate/rocker');
    const world = await physicalWorld(e.circuit, {timestep:1/hz});
    try {
      world.addMarble(e.marble);
      let expected = initialState;
      for (let i = 0; i < 4; i++) {
        // Re-stage the same ball between observations. Never reset the hinge.
        let a = i === 0 ? world.snapshot(e.marble.id) :
          world.releaseMarble(e.marble.id, e.marble.position);
        e.resetObservation(a.time);
        const before = leverSide(rocker, a);
        let result;
        for (let tick = 0; tick < 2*hz && !result; tick++) {
          world.step();
          const b = world.snapshot(e.marble.id);
          result = e.observe(a,b);
          a = b;
        }
        assert.equal(result?.status, 'exited');
        const after = leverSide(rocker, a);
        assert.notEqual(before, after);
        assert.equal(result.output, after);
        const route = e.instance.component.semantic({input:'in', state:expected, marble:e.marble});
        assert.equal(route.output, result.output);
        assert.equal(route.state, before);
        expected = route.state;
        for (let tick = 0; tick < hz/4; tick++) world.step();
        assert.equal(leverSide(rocker, world.snapshot(e.marble.id)), after);
      }
    } finally {
      world.dispose();
    }
  }
});
