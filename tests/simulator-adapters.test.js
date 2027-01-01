import test from 'node:test';
import assert from 'node:assert/strict';
import {Component} from '../src/component.js';
import {straightTrack} from '../src/components/straight-track.js';
import {makeExperiment} from '../src/simulator/catalog.js';
import {makePathExperiment} from '../src/simulator/path-experiment.js';
import {experimentLevel, experimentPresentation} from '../src/simulator/component-browser.js';
import {createSession} from '../src/simulator/session.js';

// Deliberately absent from the catalog and named differently at both ends.
function customPath() {
  const track = straightTrack();
  const part = new Component({
    ...track, name:'TestChannel', subdivisions:8, presentation:{traceColor:'red', repeatable:true},
    ports:{feed:track.ports.in, finish:track.ports.out},
    semantic({input, marble}) {
      assert.equal(input, 'feed');
      return {output:'finish', marble};
    },
  });
  return makePathExperiment({label:'Custom'}, [part.instantiate('custom')], {scale:4});
}

test('session, browser and re-entry use the same component declarations', async () => {
  const path = customPath(), display = experimentPresentation(path);
  assert.equal(experimentLevel(path), 0);
  assert.equal(display.traceColor('custom'), 'red');
  assert.equal(display.traceColor('unknown'), 'neutral');
  assert(display.repeatable);
  const session = await createSession(path, 'semantic');
  try {
    assert.equal((await session.step()).result.output, 'finish');
    session.reenterMarble();
    assert.equal((await session.step()).result.output, 'finish');
  } finally { await session.dispose(); }
  const loop = experimentPresentation(makeExperiment({component:'toggle-loop'}));
  assert.equal(loop.traceColor('gate'), 'purple');
  assert.equal(loop.traceColor('elevator'), 'blue');
  assert.equal(loop.repeatable, false);
  assert.equal(experimentPresentation(makeExperiment({component:'t-gate'})).repeatable, true);
});

test('GPU adapter samples the declared cadence and reuses the scaled release fixture', async () => {
  const path = customPath();
  let disposals = 0;
  const state = (position, time) => ({time, bodies:[{id:path.marble.id, position}]});
  const client = {
    async health() {},
    async create(scene) {
      assert.equal(scene.timestep, 2 / (60 * 8));
      const {id, position, velocity} = scene.bodies.at(-1);
      return {
        initial:state(position, 0),
        async advance(steps, {sampleEvery}) {
          assert.equal(steps, 8);
          assert.equal(sampleEvery, 2);
          return [state([1.21,.044,0], 1)];
        },
        async releaseMarble(...args) {
          assert.deepEqual(args, [id, position, velocity]);
          assert.deepEqual(velocity, [.8,0,0]);
          return state(position, 1);
        },
        async dispose() { disposals++; },
      };
    },
  };
  const session = await createSession(path, 'gpu', {client});
  try {
    assert.equal((await session.step()).result.output, 'finish');
    assert.equal((await session.reenterMarble()).current.component, 'custom');
    assert.equal((await session.step()).result.output, 'finish');
  } finally { await session.dispose(); }
  await session.dispose();
  assert.equal(disposals, 1);
  await assert.rejects(session.step(), /closed/);
});
