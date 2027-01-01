import {test} from 'node:test';
import assert from 'node:assert/strict';
import {Component} from '../src/component.js';
import {rfBit, rfDecjz} from '../research/vtech/lab/booklet/library/rf-bit.mjs';
import {roomNode} from '../research/vtech/lab/booklet/library/room.mjs';
import {rfState} from '../research/vtech/lab/booklet/rf-model.mjs';
import {rfCore} from '../research/vtech/lab/booklet/rf-physics/board.mjs';
import {checkInventory} from '../research/vtech/lab/booklet/connected/contract.mjs';
import {swappedTopology} from '../research/vtech/lab/booklet/joint-room/contract.mjs';
import {openBench, inspectInstallation} from '../research/vtech/lab/booklet/room-installation.mjs';

function checkInstalled(node, installed) {
  Component.assertInterface(node, installed);
  assert.equal(installed.id, node.id);
  assert.equal(installed.installation, undefined);
  assert.equal(rfState(installed, installed.initialState()).poses, rfState(node, node.initialState()).poses);
  const a = node.session(), b = installed.session();
  for (const inlet of node.inputs) {
    const request = {[inlet]: [{id: 'control-' + inlet, material: 'C'}]};
    const result = b.run(request, {limit: 4096});
    assert(result.ready);
    assert.deepEqual(result.outputs, a.run(request).outputs);
  }
}

test('renamed installations preserve public ports, inventory and resident identities', async () => {
  for (const id of ['private/slot', 'wire-X-0']) {
    const node = rfBit(1, 0, id);
    const {input, layout} = node.describe().installation;
    const bench = await openBench(input, layout, false, node.inputs, node.probe.request, id);
    try {
      checkInventory(bench.rig);
      checkInstalled(node, bench.rig.component);
      checkInstalled(node, rfCore(input, id));
      assert.equal(bench.parts.board.id, id);
      assert.equal(bench.parts.scope.index.size, 126);
      assert.deepEqual(bench.parts.slots.map(s => s.key), ['helper@' + id + '/X', 'helper@' + id + '/Y', 'C']);
      const join = bench.rig.links.find(link => link.id === id + '/J');
      assert.equal(join.exp.circuit.instances[0].describe().id, join.id);
    } finally { bench.dispose(); }
  }
});

test('a stock room may shadow local part names without granting placement to other assemblies', async () => {
  const room = roomNode('D', 1);
  const {layout, input} = room.installation;
  const {node} = await inspectInstallation(input, layout, room.id);
  checkInstalled(room, node);
  const bench = await openBench(input, layout, true, room.inputs, room.probe.request, room.id);
  try {
    bench.prepare();
    for (let i = 0; i < 512 && bench.rig.status === 'running'; i++) bench.rig.step();
    assert.deepEqual(bench.allowed(), room.inputs);
  } finally { bench.dispose(); }
  for (const other of [rfDecjz(), roomNode('D', 1, 1), roomNode('D', 1, 0, swappedTopology)])
    assert.equal(other.installation, undefined);
});
