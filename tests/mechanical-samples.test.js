import {test} from 'node:test';
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {gunzipSync} from 'node:zlib';
import {execFileSync} from 'node:child_process';
import {fileURLToPath} from 'node:url';
import {makeExperiment} from '../src/simulator/catalog.js';
import {releaseEstimate} from '../src/simulator/estimate.js';
import {straightTrack} from '../src/components/straight-track.js';
import {curveTrack} from '../src/components/curve-track.js';
import {ramp} from '../src/components/ramp.js';
import {ferry} from '../src/components/ferry.js';
import {series} from '../src/wiring.js';
import {Component} from '../src/component.js';
import {add, yawVector} from '../src/geometry/transforms.js';

const calibration = new URL('../research/vtech/lab/mechanics-calibration/', import.meta.url);
const receipts = gunzipSync(readFileSync(new URL('receipts.jsonl.gz', calibration)))
  .toString().trim().split('\n').map(JSON.parse);
const arrivals = ({input}) => ({port: 'in', time: 0, marble: {material: 'B', ...input}});
function estimate(binding, event, state = binding.initialState()) {
  const outcomes = binding.run(state, [event]);
  assert.equal(outcomes.length, 1);
  return outcomes[0];
}

test('the fast physical transition preserves all recorded trials, including the escape', () => {
  const published = execFileSync(process.execPath, [fileURLToPath(new URL('publish.mjs', calibration))]);
  assert.deepEqual(published, readFileSync(new URL('../src/mechanics/samples.js', import.meta.url)));
  const bindings = new Map();
  let exits = 0;
  for (const trial of receipts) {
    const {component, status, output, port} = trial;
    if (!bindings.has(component)) bindings.set(component, makeExperiment({component}).boundary.timed());
    const result = estimate(bindings.get(component), arrivals(trial));
    if (status !== 'exited') {
      assert.equal(result.status, 'failed');
      assert.equal(result.failure.reason, status);
      assert.deepEqual(result.outputs, []);
      continue;
    }
    exits++;
    assert.equal(result.status, 'ready');
    assert.equal(result.outputs.length, 1);
    const [emission] = result.outputs;
    assert.equal(emission.source, 'sample');
    assert.equal(emission.port, port);
    assert.equal(emission.time, output.time);
    assert.equal(result.readyTime, output.time);
    assert.equal(emission.marble.id, trial.input.id);
    for (const field of ['position', 'velocity', 'spin'])
      assert.deepEqual(emission.marble[field], output[field]);
  }
  assert.equal(exits, 71);
  assert.equal(receipts.length, 72);
});

test('interpolation is local to one release class, without extrapolating or concealing failures', () => {
  const trial = makeExperiment({component: 'straight-track'});
  const prediction = (trial, speed, properties = {}) => releaseEstimate({
    ...trial, marble: {...trial.marble, velocity: [speed, 0, 0], ...properties},
  });
  const value = prediction(trial, .6);
  assert.equal(value.source, 'interpolation');
  assert(value.time > prediction(trial, .8).time && value.time < prediction(trial, .4).time);
  assert(value.speed > prediction(trial, .4).speed && value.speed < prediction(trial, .8).speed);
  for (const change of [{mass: .01}, {radius: .012}, {spin: [1, 2, 3]}, {position: [0, 0, 0]}])
    assert.equal(prediction(trial, .4, change).status, 'inadmissible');
  for (const v of [.1, .81]) assert.equal(prediction(trial, v).status, 'inadmissible');
  const bend = makeExperiment({component: 'curve-track'});
  assert.equal(prediction(bend, .6).status, 'inadmissible');
  assert.equal(prediction(bend, .8).reason, 'escaped');
  assert.equal(prediction(makeExperiment({component: 'ferry'}), .6).status, 'inadmissible');
  assert.equal(releaseEstimate(makeExperiment({component: 'ramp'})).status, 'inadmissible');
  assert.equal(releaseEstimate(makeExperiment({component: 'two-tracks'})), null);
});

test('a placement carries its physical transition into world coordinates and preserves identities', () => {
  const position = [1, 2, -1], yaw = Math.PI / 2;
  const node = straightTrack().instantiate('newId', {position, yaw});
  const trial = receipts[0], event = arrivals(trial);
  const world = p => add(position, yawVector(p, yaw));
  event.marble.position = world(trial.input.position);
  event.marble.velocity = yawVector(trial.input.velocity, yaw);
  event.marble.material = 'C';
  event.time = 10;
  for (const subject of [node, node.definition()]) {
    const [out] = estimate(subject.timed(), event).outputs;
    assert.equal(out.marble.material, 'C');
    assert.equal(out.time, 10 + trial.output.time);
    assert.deepEqual(out.marble.position, world(trial.output.position));
    assert.deepEqual(out.marble.velocity, yawVector(trial.output.velocity, yaw));
  }
});

test('profiles do not silently transfer to altered parts, unmeasured seams or unknown rotor phases', () => {
  for (const node of [straightTrack({length: .5}), curveTrack({turn: -90}), ramp({drop: .1}),
    new Component({...straightTrack(), physical: () => ({bodies: []})})]) {
    assert.equal(node.describe().capabilities.transfer, false);
    assert.throws(() => node.timed(), /Missing mechanical profile/);
  }
  const pair = series('pair', straightTrack().instantiate('left'), straightTrack().instantiate('right', {position: [.3, 0, 0]}));
  assert.throws(() => pair.timed(), /Missing mechanical handoff/);
  const wheel = ferry().timed();
  const arrival = arrivals(receipts.find(t => t.component === 'ferry'));
  const after = estimate(wheel, arrival);
  assert.equal(after.status, 'ready');
  assert.equal(estimate(wheel, {...arrival, time: after.readyTime}, after).status, 'inadmissible');
});

test('a nested group delegates to local transfers and binds only the seam between them', () => {
  const left = straightTrack().instantiate('left');
  const right = straightTrack().instantiate('right', {position: [.3, 0, 0]});
  const pair = series('pair', left, right);
  let transfers = 0;
  // Synthetic adapter. This imposes a new standard release. A passive
  // connection would require its own measured transfer instead.
  const model = pair.timed({
    handoff() {
      return ({time, marble}) => {
        transfers++;
        return {time: time + .2, marble: {...marble,
          position: [.32, .013, 0], velocity: [.4, 0, 0], spin: [0, 0, 0]}};
      };
    },
  });
  const event = arrivals(receipts[0]);
  event.port = pair.inputs[0];
  const result = estimate(model, event);
  const second = receipts.find(t => t.component === 'straight-track' && t.speed === .4 && !t.offset && !t.rolling);
  assert.equal(result.status, 'ready');
  assert.equal(transfers, 1);
  assert.equal(result.outputs[0].time, receipts[0].output.time + .2 + second.output.time);
  assert.equal(result.outputs[0].port, pair.outputs[0]);
  assert.equal(result.outputs[0].marble.id, event.marble.id);
  assert.equal(result.outputs[0].source, 'sample');
});
