import assert from 'node:assert/strict';
import {direct, newRun} from './model.mjs';
import {compileRockerNet, RockerNet} from './rocker-net.mjs';
const ordinary = ['bit', 'loop', 'counter', 'inc', 'dec'];
let cases = 0,
  passages = 0;
for (const lesson of direct.filter((x) => ordinary.includes(x.direct)))
  for (const input of lesson.inputs) {
    const r = newRun(lesson, input);
    assert.equal(r.net.kind, 'ordinary-rockers');
    assert.equal(r.net.topology.parts.length, ['bit', 'loop'].includes(lesson.direct) ? 1 : 2);
    for (const p of r.net.topology.parts) {
      assert.equal(p.inputs, 1);
      assert.equal(p.outputs, 2);
      assert.equal(p.kind, 'seesaw');
    }
    while (!r.done) {
      const x = r.step();
      assert.equal(x.events.length, 1);
      assert.equal(x.events[0].kind, 'rocker');
      assert.equal(x.events[0].newPose, 1 - x.events[0].oldPose);
      assert.equal(x.events[0].out, x.events[0].newPose);
      passages++;
    }
    assert.equal(r.net.contacts, r.net.calls);
    assert.equal(r.net.debt, 0);
    cases++;
  }
for (const lesson of direct.filter((x) => !ordinary.includes(x.direct)))
  for (const input of lesson.inputs) {
    const r = newRun(lesson, input);
    assert.notEqual(r.net.kind, 'ordinary-rockers');
    assert(r.step().events.some((x) => x.kind !== 'rocker'));
  }
assert.throws(() => compileRockerNet({wire: [1, -2, -4], initial: [0], entry: 0}), /Blind/);
assert.throws(() => compileRockerNet({wire: [-2, -2, -4], initial: [0], entry: 1}), /ordinary/);
assert.throws(() => compileRockerNet({wire: [0, 2, -4], initial: [0], entry: 0}), /Blind/);
console.log({
  ordinaryCases: cases,
  actualSeesawPassages: passages,
  oneContactPerPassage: true,
  sharedUnchanged: true,
  invalidBlindRejected: true,
});
