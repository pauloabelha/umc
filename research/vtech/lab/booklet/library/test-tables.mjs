// Exercise the three Semantics modes without a browser. Traverse every
// direct subassembly. Compiled boards repeat the same room and join kinds
// thousands of times, so inspect one complete subtree of each kind per board.
import assert from 'node:assert/strict';
import {describe} from './index.mjs';
import {transitionCases} from './table.mjs';
import {lessons, newRun} from '../model.mjs';
import {simpleExperiment} from '../loop/simple.mjs';
import {poweredRoom} from './powered.mjs';
import {createPoweredRoomPhysics} from '../shared-physics/room.mjs';

const stats = {components: 0, rows: 0};
function visit(node, repeated = false) {
  stats.components++;
  const seed = node.initialState();
  for (const mode of ['idle', 'single', 'together']) {
    const rows = transitionCases(node, mode);
    stats.rows += rows.length;
    assert(rows.length, node.id);
    if (mode === 'single')
      for (const port of node.inputs)
        for (const material of ['B', 'C'])
          assert(
            rows.some((r) => r.arrivals.some((a) => a.port === port && a.token.material === material)),
            node.id + '.' + port + ' ' + material,
          );
    for (const row of rows) {
      if (mode === 'idle') {
        assert.equal(row.arrivals.length, 0);
        assert.equal(row.exits.length, 0);
        assert.equal(row.after, row.before);
      }
      if (row.error) {
        assert(['Order required', 'Mixed pair required', 'Still running'].includes(row.error));
      } else {
        assert(row.rounds > 0 && row.after !== undefined);
        for (const {port, token} of row.exits) assert(node.outputTypes[port].includes(token.material));
      }
    }
  }
  assert.deepEqual(node.initialState(), seed, node.id);
  const parts = repeated ? new Map(node.children.map((c) => [c.kind, c])).values() : node.children;
  for (const child of parts) visit(child);
}
for (const lesson of lessons) {
  const run = newRun(lesson, lesson.example);
  visit(describe(run), !lesson.direct);
  if (lesson.direct === 'dec') visit(describe(run, 'direct-problem'));
}
for (const id of ['merge', 'magnetic', 'barrel']) visit(describe(null, id));
visit(describe(null, 'simple-loop', simpleExperiment()));
const rig = await createPoweredRoomPhysics({bit: 1});
try {
  visit(poweredRoom(1, rig.routes));
} finally {
  rig.dispose();
}
console.log(stats);
