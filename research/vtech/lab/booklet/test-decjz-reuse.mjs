import assert from 'node:assert/strict';
import {direct, newRun} from './model.mjs';
import {decjzInventory, decjzConnections} from './decjz-contract.mjs';
import {initial, expected, fromNative, UNUSED} from '../../papers/umc-course/primitives/two-bit.mjs';
import {crossSL} from '../../papers/umc-course/engine/sl-network.mjs';
const lesson = direct.find((x) => x.direct === 'decjz');
const names = ['A', 'B'],
  report = [];
const word = (n) => n.toString(2).padStart(2, '0');
let runs = 0,
  calls = 0,
  contacts = 0,
  baseCost = 0,
  maxDebt = 0;
const observedDebts = new Set();
for (const priority of ['control', 'helper', 'random'])
  for (const idle of ['hold', 'drain', 'random'])
    for (let seed = 1; seed <= 20; seed++)
      for (let start = 0; start < 4; start++) {
        const r = newRun(lesson, [start], {priority, idle, seed});
        assert.throws(() => r.admit());
        let n = start;
        for (let repetition = 0; repetition < 8; repetition++) {
          const trace = [],
            before = r.net.snapshot();
          while (!r.done) {
            const x = r.step(),
              c = x.crossing;
            trace.push({
              part: names[c.site],
              entry: c.entrance === 'S' ? 'Branch' : 'Blind',
              word: word(fromNative(r.net.bits)),
              next: c.next,
            });
          }
          const exp = expected('decjz', n),
            after = r.net.snapshot();
          assert.equal(r.observed.data, exp.value);
          assert.equal(r.net.cursor, exp.exit);
          assert.deepEqual(
            trace.map((x) => x.word),
            n === 0 ? ['01', '11', '10', '00'] : n === 2 ? ['11', '01'] : [word(n - 1)],
          );
          assert.equal(after.baseCost - before.baseCost, n === 0 ? 28 : n === 2 ? 4 : 2);
          assert.equal(after.contacts + after.debt, after.baseCost);
          maxDebt = Math.max(maxDebt, after.debt);
          observedDebts.add(after.debt);
          if (priority === 'control' && idle === 'hold' && seed === 1 && repetition === 0)
            report.push({
              initial: word(n),
              trace,
              output: exp.exit === -3 ? 'ZERO' : 'DECREMENTED',
              state: word(exp.value),
              contactDelta: after.contacts - before.contacts,
              debt: after.debt,
            });
          runs++;
          n = exp.value;
          if (repetition < 7) {
            r.admit();
            assert.deepEqual(
              {...r.net.snapshot(), cursor: after.cursor},
              after,
              'Admission changed retained bits, helper stages, or counters',
            );
          }
        }
        calls += r.net.calls;
        contacts += r.net.contacts;
        baseCost += r.net.baseCost;
      }
// Remove each real board wire independently; a public case must fail.
const failures = [];
for (let edge = 0; edge < 6; edge++) {
  const bad = initial('decjz', 0).wire.slice();
  bad[edge] = UNUSED;
  const detected = [];
  for (let n = 0; n < 4; n++) {
    const cfg = initial('decjz', n);
    let cursor = cfg.entry,
      steps = 0;
    while (cursor >= 0 && steps++ < 8) cursor = crossSL(bad, cfg.initial, cursor).next;
    const exp = expected('decjz', n);
    if (cursor !== exp.exit || fromNative(cfg.initial) !== exp.value) detected.push(word(n));
  }
  assert.ok(detected.length);
  failures.push({edge, detected});
}
console.log(
  JSON.stringify(
    {
      inventory: decjzInventory,
      connections: decjzConnections,
      report,
      runs,
      calls,
      contacts,
      baseCost,
      maxDebt,
      observedDebts: [...observedDebts].sort(),
      brokenWireFailures: failures,
      scope:
        'Repeated semantic admission; state and pending debt retained, not a connected physical assembly.',
    },
    null,
    2,
  ),
);
