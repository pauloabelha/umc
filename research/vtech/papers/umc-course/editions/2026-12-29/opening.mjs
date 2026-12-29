// Follow the same contacts the interactive reader checks against UMC.
// The observation point is A.in. Neither of A's arms is an external exit.
import assert from 'node:assert/strict';
import {lessons, newRun} from '../../../../lab/booklet/model.mjs';
import {createLoop} from '../../../../lab/booklet/loop/index.mjs';
import {makeCompact} from '../../../../lab/booklet/compact/assembly.mjs';
import {NORMAL, ZERO_OR_WRAP} from '../../primitives/two-bit.mjs';

const run = (name, word) => newRun(lessons.find(l => l.id === 'direct-' + name), [word]);
const route = ['merge', 'lift', 'bend1', 'bend2', 'level1', 'level2', 'level3', 'level4',
  'back', 'bend3', 'return', 'funnel'].map(id => id + '.out');

async function visits(start) {
  const loop = run('loop', start);
  const rows = [];
  for (let i = 0; i < 101; i++) {
    if (loop.done) loop.admit(); // Continue the same run at a batch boundary.
    const {events: [e], observed} = loop.step();
    assert.deepEqual(e.path, [...(i ? [] : ['funnel.out']), e.out ? 'A.right' : 'A.left', ...route]);
    assert.deepEqual([e.site, e.next, e.oldPose, e.newPose, e.out, e.marble],
      [0, 0, start ^ (i & 1), observed.data, 1 - e.oldPose, 'B']);
    rows.push([e.marble, e.oldPose, e.newPose, e.out]);
  }
  assert.deepEqual(rows.slice(2), rows.slice(0, -2));
  // Output is an observation of the chosen arm. Right writes 0 and left writes 1.
  const digits = rows.map(([, , , arm]) => 1 - arm);
  assert.deepEqual(digits, rows.map(([, old]) => old));
  assert.equal(digits.slice(0, 8).join(''), start ? '10101010' : '01010101');
  // One flip survives the removal. A return does not.
  const cut = await createLoop({mode: 'semantic', make: makeCompact, cut: true, bit: start});
  const end = cut.step(32);
  assert.deepEqual([end.status, end.laps, end.bit], ['failed', 0, 1 - start]);
  assert.equal(cut.events.filter(e => e.component === 'A').length, 1);
  cut.dispose();
  return rows.slice(0, 4);
}

function trace(kind, word) {
  const machine = run(kind, word);
  const sites = [];
  do {
    const {events: [event]} = machine.step();
    sites.push(event.site);
    assert.ok(sites.length <= 2);
  } while (!machine.done && machine.laps === 0);
  const after = machine.observed.data;
  assert.deepEqual(sites, kind === 'bit' || ((word & 1) === Number(kind === 'dec')) ? [0] : [0, 1]);
  const exit = machine.net.cursor;
  if (kind === 'counter') assert.equal(exit, 0);
  else assert.ok([NORMAL, ZERO_OR_WRAP].includes(exit));
  return [word, after, Number(exit === ZERO_OR_WRAP)];
}

const rows = {loop: await visits(0), reverse: await visits(1)};
for (const key of ['bit', 'counter', 'inc', 'dec'])
  rows[key] = Array.from({length: key === 'bit' ? 2 : 4}, (_, word) => trace(key, word));
console.log(JSON.stringify(rows));
