import {test} from 'node:test';
import assert from 'node:assert/strict';
import {Component} from '../src/component.js';
import {lessonFor} from '../research/vtech/lab/booklet/booklet.mjs';
import {boards} from '../research/vtech/lab/booklet/library/boards.mjs';
import {newRun} from '../research/vtech/lab/booklet/model.mjs';
import {presentRun} from '../research/vtech/lab/booklet/run-presentation.mjs';
import {directLayout} from '../research/vtech/lab/booklet/diagram.mjs';

test('a new component renders its boundary without a catalog entry or an inferred installation', () => {
  const node = Component.leaf({
    id: 'sample', kind: 'Barrel', inputs: ['arrive'], outputs: ['leave'],
    transition: 'Pass through.', limits: 'No measured track.',
    receive: ({token}) => ({output: 'leave', emitted: [token], held: []}),
    presentation: {publication: {links: [['Study', 'https://example.org/report']]}},
  });
  const page = lessonFor({id: 'unlisted'}, null, null, node);
  assert.equal(page.component, node);
  assert.equal(page.start, 'native');
  assert.equal(page.available.physics, 'open');
  assert.equal(page.evidence().reason, node.limits);
  assert.equal(page.references[0].href, 'https://example.org/report');
  let surface;
  const view = page.layers.native.mount({replaceChildren(value) { surface = value; }});
  assert.deepEqual(surface.inputs, ['arrive']);
  assert.deepEqual(surface.outputs, ['leave']);
  view.dispose();
});

test('a supplied board protocol survives renaming even when its id matches a different device', () => {
  const lesson = {
    id: 'magnetic', title: 'Alternate circuit', direct: 'custom',
    board: boards.loop, inputs: [[0], [1]], example: [0],
  };
  const run = newRun(lesson, lesson.example);
  const {component} = presentRun(run);
  assert.deepEqual(component.inputs, ['drop']);
  assert.deepEqual(component.outputs, []);
  assert.equal(directLayout(run).loop, true);
  assert.equal(component.bench, lesson.board.bench);
  assert.deepEqual(component.visits('C')[0], ['C', '0 → 1', '∅', 'C', '0']);
  assert.equal(run.net.calls, 0);
  assert.equal(run.step().observed.data, 1);
});

test('renamed boards keep their wired terminal positions and labels', () => {
  function layout(board, direct) {
    const lesson = {id: 'unlisted', title: 'New board', direct, board, inputs: [[0]], example: [0]};
    return directLayout(newRun(lesson, lesson.example));
  }
  const up = layout(boards.inc, 'dec');
  assert.equal(up.doneOnRight, true);
  assert.equal(up.limitLabel, 'Overflow');
  const down = layout(boards.dec, 'inc');
  assert.equal(down.doneOnRight, false);
  assert.equal(down.limitLabel, 'Underflow');
  const custom = {...boards.inc, exitLabels: {[-3]: 'Custom exit A'}};
  assert.equal(layout(custom, undefined).limitLabel, 'Custom exit A');
  assert.equal(layout(boards.counter, 'bit').loop, true);
  assert.equal(layout(boards.bit, 'counter').loop, false);
  assert.equal(layout(boards.shared, 'bit').shared, true);
});

test('an unregistered installation mounts from its own contract and releases a late view', async () => {
  let opened = 0, disposed = 0, finish;
  const node = Component.leaf({
    id: 'opaque', inputs: [], outputs: [],
    receive() { throw Error('No external inlet'); },
    install(component) { return {component, step() {}, snapshot() {}, dispose() {}}; },
    display(component, host, {view}) {
      assert.equal(view, 'installation');
      opened++;
      return new Promise(resolve => { finish = () => resolve({dispose() { disposed++; }}); });
    },
  });
  const page = lessonFor({id: 'uncatalogued'}, null, null, node);
  assert.equal(page.available.physics, 'candidate');
  const host = {querySelector: () => ({
    ownerDocument: {createElement: () => ({remove() {}})}, replaceChildren() {},
  })};
  const session = page.layers.physics.mount(host);
  await Promise.resolve();
  assert.equal(opened, 1);
  session.dispose();
  finish();
  await session.ready;
  assert.equal(disposed, 1);
});
