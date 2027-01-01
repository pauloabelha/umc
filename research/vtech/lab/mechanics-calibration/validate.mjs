// Remove the middle speed from every release family before predicting it.
// This checks interpolation at one speed in the same simulator.
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {gunzipSync} from 'node:zlib';
import {makeExperiment} from '../../../../src/simulator/catalog.js';
import {sampledTransfer} from '../../../../src/mechanics/sampled-transfer.js';
import {samples} from '../../../../src/mechanics/samples.js';

const data = gunzipSync(readFileSync(new URL('receipts.jsonl.gz', import.meta.url)));
const trials = data.toString().trim().split('\n').map(JSON.parse);
const distance = (x, y) => Math.hypot(...x.map((v, i) => v - y[i]));
for (const [component, rows] of Object.entries(samples)) {
  const node = makeExperiment({component}).boundary;
  const fit = sampledTransfer(rows.filter(([v]) => v !== .4), {
    level: node.gravity === 'level', driven: node.gravity === 'rise',
  });
  const model = node.timed({profile: () => fit(node.describe())});
  const tests = trials.filter(t => t.component === component && t.speed === .4);
  const errors = [];
  for (const {input, output, port} of tests) {
    const [result] = model.run(model.initialState(), [
      {port: node.inputs[0], time: 0, marble: {material: 'B', ...input}},
    ]);
    if (result.status === 'inadmissible') continue;
    assert.equal(result.status, 'ready');
    const [prediction] = result.outputs;
    assert.equal(prediction.source, 'interpolation');
    assert.equal(prediction.port, port);
    errors.push({
      seconds: Math.abs(prediction.time - output.time),
      velocity: distance(prediction.marble.velocity, output.velocity),
      spin: distance(prediction.marble.spin, output.spin),
    });
  }
  const worst = field => errors.length ? Math.max(...errors.map(e => e[field])) : null;
  console.log(JSON.stringify({component, tests: tests.length, predicted: errors.length,
    maxTimeError: worst('seconds'), maxVelocityError: worst('velocity'), maxSpinError: worst('spin')}));
}
