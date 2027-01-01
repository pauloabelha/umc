import test from 'node:test';
import assert from 'node:assert/strict';
import {direct, newRun} from '../research/vtech/lab/booklet/model.mjs';
import {presentRun} from '../research/vtech/lab/booklet/run-presentation.mjs';
import {portFields} from '../research/vtech/lab/booklet/controls.mjs';

test('port choices use stable identifiers independently of the displayed vocabulary', () => {
  const node = {
    inputs: ['west', 'east'],
    inletLabels: {west: 'A', east: 'B'},
    inputTypes: {west: ['amber', 'clear'], east: ['amber', 'clear']},
    typeLabels: {amber: 'Amber'},
  };
  const [entry, type] = portFields(node);
  assert.deepEqual(entry.options, [
    {value: 'west', label: 'A'},
    {value: 'east', label: 'B'},
  ]);
  assert.deepEqual(type.options, [
    {value: 'amber', label: 'Amber'},
    {value: 'clear', label: 'clear'},
  ]);
  assert.deepEqual(portFields({inputs: []}), []);
});

test('the material selector preserves each inlet alphabet even when choices overlap', () => {
  const inputTypes = {left: ['amber'], right: ['clear'], both: ['clear', 'amber']};
  const [, field] = portFields({inputs: Object.keys(inputTypes), inputTypes});
  assert.deepEqual(field.options.map(option => option.value), ['amber', 'clear']);
  assert.deepEqual(field.inputTypes, inputTypes);
  assert(Object.isFrozen(field.inputTypes.left));
});

test('the first and later requests select the same public inlets, preserving the running network', () => {
  for (const lesson of direct.filter((l) => l.inputs[0].length > 1)) {
    for (const input of lesson.inputs) {
      const run = newRun(lesson, input);
      const view = presentRun(run);
      const [inlet] = portFields(view.component);
      const other = inlet.options.find((o) => o.value !== input[1]).value;
      assert.equal(view.inlet, input[1]);
      assert.throws(() => run.begin(view.request('missing')), /Invalid register request/);
      let word = input[0],
        calls = 0;
      for (const port of [other, input[1], input[1], other, other, other, input[1]]) {
        run.begin(view.request(port));
        assert.equal(run.net.calls, calls);
        run.step();
        assert.equal(run.net.calls, calls + 1);
        if (!run.done) assert.throws(() => run.begin(view.request(other)), /in flight/);
        while (!run.done) run.step();
        word = port === 'inc' ? (word + 1) % 4 : port === 'dec' ? (word + 3) % 4 : Math.max(0, word - 1);
        assert.equal(run.observed.data, word);
        calls = run.net.calls;
      }
    }
  }
});

test('the shared component resolves named inlets without relying on the select order', () => {
  const lesson = direct.find((l) => l.direct === 'shared');
  for (const input of lesson.inputs) {
    const run = newRun(lesson, input);
    const view = presentRun(run);
    assert.deepEqual(view.component.inputs, ['S', 'L']);
    assert.throws(() => run.begin(view.request('helper')), /No such inlet/);
    for (const [i, port] of ['L', 'L', 'S', 'L', 'S'].entries()) {
      run.begin(view.request(port));
      const {done, observed} = run.step();
      assert(done);
      assert.equal(run.net.cursor, port === 'S' ? 1 : 0);
      assert.equal(observed.data, input[0] ^ ((i + 1) & 1));
      assert.equal(run.net.calls, i + 1);
    }
  }
});
