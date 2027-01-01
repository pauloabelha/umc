import {test} from 'node:test';
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {gunzipSync} from 'node:zlib';
import {Component} from '../src/component.js';
import {rfBit, rfDecjz} from '../research/vtech/lab/booklet/library/rf-bit.mjs';
import {roomNode} from '../research/vtech/lab/booklet/library/room.mjs';
import {rfCore} from '../research/vtech/lab/booklet/rf-physics/board.mjs';
import {boardComponent, boardCore, checkInventory} from '../research/vtech/lab/booklet/connected/contract.mjs';
import {openBench, inspectInstallation} from '../research/vtech/lab/booklet/room-installation.mjs';
import {roomReading} from '../research/vtech/lab/booklet/room-observations.mjs';

test('an observed exit cannot certify a call when the retained marble escaped', () => {
  // The pre-discharge 19-wheel fixture lost B on SL. Its contact log is a
  // negative control even though the revised collector passes the same word.
  const file = new URL('../research/vtech/lab/booklet/compact-room/physics.jsonl.gz', import.meta.url);
  const trials = gunzipSync(readFileSync(file)).toString().trim().split('\n').map(JSON.parse);
  const {history} = trials.find(({opts}) => opts.bit === 0 && opts.word === 'hSLSLL');
  const latest = history.at(-1);
  const {word, tick, status, events} = latest;
  assert.equal(tick, 74268);
  assert.equal(status, 'fail');
  assert.equal(latest.held, false);
  assert(latest.balls.some(b => b.material === 'C' && b.terminal === 'C.exit'));
  const completed = history.filter(call => call.status === 'pass').length;
  const {text, dataset} = roomReading({
    view: {word}, phase: 'failed', latest, tick, status, events, completed,
  }, false);
  assert.match(text, /C exited but B escaped/);
  assert.equal(dataset.result, 'fail');
  assert.equal(dataset.drops, 1);
  assert.equal(dataset.out, '');
  assert.equal(dataset.ready, false);
});

test('logical boards install their own physical realization with fresh state', async () => {
  for (const board of [rfBit(1, 0), boardComponent(2), roomNode('direct-shared', 1)]) {
    const view = board.describe();
    assert.equal(view.capabilities.physical, true);
    const snapshot = board.initialState();
    const a = await board.physics();
    try {
      const b = await board.physics();
      try {
        assert.notEqual(a, b);
        Component.assertInterface(board, a.component);
        assert.equal(a.component.installation, undefined);
        assert.equal(a.component.describe().capabilities.physical, false);
        assert.equal(b.snapshot().word, view.installation.input);
        assert.deepEqual(a.component.inputs, view.inputs);
        a.drop('B', 'helper');
        assert.equal(a.status, 'running');
        assert.equal(b.status, 'ready');
      } finally { b.dispose(); }
    } finally { a.dispose(); }
    assert.deepEqual(board.initialState(), snapshot);
  }
  for (const inventory of [boardCore(1), rfCore(1)]) {
    assert.equal(inventory.describe().capabilities.physical, false);
    assert.equal(inventory.installation, undefined);
  }
  const guard = rfDecjz();
  assert.equal(guard.describe().capabilities.physical, false);
  await assert.rejects(guard.physics(), /Incomplete physical placement/);
});

test('a worker restores all four RF starts without a caller-supplied backend or wiring', async () => {
  for (const x of [0, 1]) for (const y of [0, 1]) {
    const board = rfBit(x, y);
    const {installation, inputs, probe} = board.describe();
    const {input, layout} = structuredClone(installation);
    const bench = await openBench(input, layout, false, inputs, probe.request);
    try {
      checkInventory(bench.rig);
      assert.deepEqual(bench.allowed(), []);
      assert(bench.canPrepare());
      assert.throws(() => bench.send('unknown'), /Unknown inlet/);
      const view = structuredClone(bench.observe());
      const {dataset} = roomReading({view, phase:'prepare', tick:0, status:'ready', events:[], completed:0}, false);
      assert.equal(dataset.poses, String(x) + y);
      assert.equal(dataset.digit, x ^ y);
      assert.equal(structuredClone(bench.parts).scope.index.size, 126);
    } finally { bench.dispose(); }
  }
});

test('marker providers share the installed interface and reject incompatible recipes', async () => {
  const shared = roomNode('direct-shared', 1);
  const connected = boardComponent(3);
  for (const [node, layout] of [[shared, 'shared'], [shared, 'compact'], [shared, 'reference'],
                               [connected, connected.installation.layout]]) {
    const {input} = node.installation;
    const installed = await inspectInstallation(input, layout);
    Component.assertInterface(node, installed.node);
    const bench = await openBench(input, layout, true, node.inputs, node.probe.request);
    try {
      bench.prepare();
      for (let i = 0; i < 512 && bench.rig.status === 'running'; i++) bench.rig.step();
      assert.deepEqual(bench.allowed(), node.inputs);
    } finally { bench.dispose(); }
  }
  await assert.rejects(inspectInstallation(0, 'constructor'), /Unknown installation/);
  await assert.rejects(shared.physics({layout:'connected'}), /Unknown shared bit installation/);
  await assert.rejects(openBench(1, 'shared', false, ['bad'], 'C'), /Mismatched worker interface/);
});
