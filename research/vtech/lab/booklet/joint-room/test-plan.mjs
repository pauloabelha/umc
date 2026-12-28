import assert from 'node:assert/strict';
import {createSharedRoom, createJointRoom, center} from './bank.mjs';
import {jointRoom} from './contract.mjs';
import {searchRoom} from './plan.mjs';
import {triangles} from '../loop/clearance.mjs';
// Collapse only composite boundaries and compare the resulting links
// with the connection register carried by the actual physics installation.
function checkEdges(rig, bit) {
  const tree = jointRoom(bit, rig.routes, rig.topology);
  const collect = (node) => [node, ...node.children.flatMap(collect)];
  const nodes = collect(tree);
  const links = new Map(nodes.flatMap((n) => n.wires.map((w) => [w.from, w.to])));
  const expected = [];
  for (const part of nodes.filter((n) => !n.children.length)) {
    for (const port of part.outputs) {
      const from = part.id + '.' + port;
      let to = links.get(from);
      const seen = new Set();
      while (links.has(to)) {
        assert(!seen.has(to));
        seen.add(to);
        to = links.get(to);
      }
      if (!to.startsWith(tree.id + '.')) expected.push([from, to]);
    }
  }
  assert.deepEqual(rig.board.edges.map(({from, to}) => [from, to]).sort(), expected.sort());
}
for (const bit of [0, 1]) {
  let summary;
  const actual = await createSharedRoom(bit);
  const rig = await createJointRoom({
    ...center,
    bit,
    swapped: true,
    onInstall(world, parts, {plan}) {
      const {plans, bound} = searchRoom(parts);
      assert.equal(
        plans[0].lifts,
        bound.reduce((sum, r) => sum + r.lifts, 0),
      );
      assert.deepEqual(
        bound.map((r) => r.lifts),
        [3, 5],
      );
      assert.equal(plan.lifts, plans[0].lifts);
      const signature = ({placement, routes}) => [
        placement.id,
        routes.map((r) => [r.head.id, r.head.at, r.socket.id, r.lifts, r.residual]),
      ];
      assert(plans.some((p) => JSON.stringify(signature(p)) === JSON.stringify(signature(plan))));
      const byLayout = {};
      for (const p of plans) byLayout[p.layout] ??= p.lifts;
      assert.deepEqual(byLayout, {swapped: 8, paired: 9, joint: 13});
      summary = {bit, bound, plans: plans.length, byLayout, selected: signature(plan)};
    },
  });
  try {
    assert.deepEqual(rig.returnExp, actual.returnExp);
    checkEdges(actual, bit);
    const {bodies, parts} = actual.returnExp;
    const boxes = bodies.map((b) => triangles(b).bounds);
    const envelope = ['x', 'z', 'y'].map(
      (key) => Math.max(...boxes.map((b) => b.max[key])) - Math.min(...boxes.map((b) => b.min[key])),
    );
    assert.equal(parts.length, 22);
    assert.equal(bodies.filter((b) => b.drive).length, 8);
    console.log(JSON.stringify({...summary, returnExtent: envelope}));
  } finally {
    rig.dispose();
    actual.dispose();
  }
}
