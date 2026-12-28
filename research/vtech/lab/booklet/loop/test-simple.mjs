import assert from 'node:assert/strict';
import {createSimple, simpleExperiment} from './simple.mjs';
import {buildDisplay} from '../part-view.mjs';

const materials = ['B', 'C'],
  modes = ['semantic', 'physics'];
const {connections} = simpleExperiment().circuit;
const outlets = connections.map((c) => c.from.component);
const baseline = new Map();

for (const material of materials)
  for (const mode of modes)
    for (const cut of [false, true]) {
      const run = await createSimple({material, mode, cut});
      try {
        const display = buildDisplay(run.exp, true);
        assert.equal(display.byId.size, cut ? 8 : 9);
        assert(![...display.byId.values()].some((p) => p.kind === 'M-08 Bit'));
        let s = run.snapshot();
        while (s.laps < 3 && s.status !== 'failed' && s.current.time < 80)
          s = run.step(mode === 'physics' ? 32 : 1);
        console.log(
          JSON.stringify({
            mode,
            material,
            cut,
            laps: s.laps,
            reason: s.reason,
            time: s.current.time,
            events: run.events,
          }),
        );
        assert.equal(s.laps, cut ? 0 : 3);
        assert.equal(s.status === 'failed', cut);
        if (!cut) {
          assert.equal(run.events.filter((e) => e.lap).length, 3);
          assert.deepEqual(
            run.events.map((e) => e.component),
            [...outlets, ...outlets, ...outlets],
          );
          baseline.set(mode + material, run.events);
        }
      } finally {
        run.dispose();
      }
    }

// Measure the first close approach to the lowered plate. The distance is
// from the surface of the sphere to the upstream face in metres. A slight
// negative value indicates contact penetration in the discrete solver.
function observeStop({current}, frame, plate, radius) {
  const [x, y, z] = current.position.map((p, i) => p - frame.position[i]);
  const [nx, , nz] = frame.normal;
  const [thickness, height, width] = plate.shape.size;
  if (y < 0 || y > height || Math.abs(x * nz - z * nx) > width / 2) return;
  const clearance = -(x * nx + z * nz) - radius - thickness / 2;
  if (Math.abs(clearance) <= 0.0001) return {time: current.time, position: current.position, clearance};
}

for (const material of materials)
  for (const mode of modes) {
    await assert.rejects(createSimple({mode, material, cut: 'missing.out'}), /Unknown cut/);
    for (const [i, {from, to}] of connections.entries()) {
      const cut = from.component + '.' + from.port;
      const run = await createSimple({material, mode, cut});
      try {
        const {exp, events} = run;
        const frame = exp.circuit.port(from.component, from.port);
        const plate = exp.bodies.find((b) => b.owner === 'stop');
        const physics = mode === 'physics';
        assert.equal(!!plate, physics);
        let s = run.snapshot(),
          approach;
        while (s.status === 'running' && s.laps < 2 && s.current.time < 30) {
          s = run.step();
          if (physics && !approach && s.current.time >= 8 && s.current.component === from.component)
            approach = observeStop(s, frame, plate, exp.radius);
        }
        // The first full lap and all preceding crossings of the second must
        // agree with the uninterrupted run, including identity and timing.
        assert.deepEqual(events, baseline.get(mode + material).slice(0, connections.length + i));
        assert.equal(s.laps, 1);
        assert.equal(s.status, 'failed');
        assert.equal(s.reason, physics ? 'return timeout' : 'Disconnected output ' + cut);
        if (physics) assert(approach, 'No measured approach to ' + cut);
        console.log(
          JSON.stringify({
            mode,
            material,
            cut,
            to: to.component + '.' + to.port,
            laps: s.laps,
            reason: s.reason,
            time: s.current.time,
            position: s.current.position,
            approach,
            marble: events[0].marble,
            crossings: events.map((e) => [e.component, e.tick]),
          }),
        );
      } finally {
        run.dispose();
      }
    }
  }
