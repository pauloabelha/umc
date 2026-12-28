import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {gunzipSync} from 'node:zlib';
import {jointRoom} from '../joint-room/contract.mjs';
import {createRoomSemantics} from '../shared-physics/semantic.mjs';
import {separatorProfile} from '../joint-room/bank.mjs';
import {fixture, room, trials} from './room.mjs';
import {screen} from './screen.mjs';

const read = (name) => {
  const raw = readFileSync(new URL(name, import.meta.url));
  return (name.endsWith('.gz') ? gunzipSync(raw) : raw)
    .toString()
    .trim()
    .split('\n')
    .map((s) => JSON.parse(s));
};
const original = read('../joint-room/physics.jsonl.gz');
const rooms = read('rooms.jsonl.gz');
const shots = read('screen.jsonl');
assert.deepEqual(separatorProfile, {rim: 0.4, balance: 2.6});
assert.deepEqual(
  rooms.map(({history, ...task}) => task),
  [...trials()],
);
assert.deepEqual(rooms[0].history, original[146].history);
assert.deepEqual(rooms[1].history, original[162].history);

// The observer logs ports, not the internal motion of every leaf. Project
// the interpreter precisely onto those planes, allowing independent lanes.
function projected(events, material) {
  return events
    .filter(
      (e) =>
        e.material === material &&
        /^(merge\d(?:\/bowl)?|B\/receiver|X\/strip|S[01]\/strip|[CDH])\./.test(e.port),
    )
    .map((e) => e.port.replace(/\/(bowl|receiver|strip)\./, '.'));
}
const totals = {};
for (const task of rooms) {
  const {stage, bit, word, rim, balance, history} = task;
  const group = (totals[stage] ??= {worlds: 0, finished: 0, requests: 0, passed: 0});
  group.worlds++;
  const rig = await fixture(task);
  try {
    assert.equal(rig.returnExp.bodies.filter((b) => b.drive).length, 8);
    const semantic = createRoomSemantics(rig, bit, jointRoom(bit, rig.routes, rig.topology));
    let tick = 0;
    for (const [i, row] of history.entries()) {
      const key = i ? word[i - 1] : 'helper';
      const type = i ? 'C' : 'B';
      assert.equal(row.tick, tick + row.elapsed);
      assert(row.events.every((e) => e.tick > tick && e.tick <= row.tick));
      tick = row.tick;
      if (i) group.requests++;
      semantic.drop(type, key);
      while (semantic.status === 'running') semantic.step();
      const ref = semantic.history.at(-1);
      for (const key of ['material', 'inlet', 'old']) assert.equal(row[key], ref[key]);
      if (row.status === 'fail') {
        assert.equal(i, history.length - 1);
        assert.equal(row.exit, null);
        assert(row.cause);
        break;
      }
      for (const key of ['status', 'held', 'settled', 'phase', 'exit', 'word'])
        assert.deepEqual(row[key], ref[key]);
      for (const m of ['B', 'C'])
        assert.deepEqual(
          row.events.filter((e) => e.material === m).map((e) => e.port),
          projected(ref.events, m),
        );
      if (i) group.passed++;
    }
    if (history.at(-1).status === 'pass') {
      assert.equal(history.length, 1 + word.length);
      group.finished++;
    } else if (stage === 'original') {
      assert(history.at(-1).events.some((e) => e.port === 'X.control' && e.material === 'B'));
    } else {
      assert.equal(balance, 2.5);
      assert.equal(bit, 0);
      assert.equal(rim, 0.4);
      const failure = history.at(-1);
      assert.equal(failure.phase.H, 0);
      assert.deepEqual(
        failure.events.filter((e) => e.port === 'B.out').map((e) => e.material),
        ['B', 'C', 'C'],
      );
    }
  } finally {
    rig.dispose();
  }
}
assert.deepEqual(
  Object.fromEntries(Object.entries(totals).map(([name, r]) => [name, [r.finished, r.worlds]])),
  {original: [0, 2], pilot: [1, 1], repeat: [11, 12], grid: [17, 18], holdout: [4, 4]},
);
console.log(totals);
const isolated = {};
for (const row of shots) {
  const {stage, cut, contact, out, pass, clearanceMM} = row;
  const group = (isolated[stage] ??= {pairs: 0, passed: 0});
  group.pairs++;
  assert.equal(pass, out.B?.port === 'near' && out.C?.port === 'far');
  if (cut) {
    assert(!pass && !contact.B[cut] && !contact.C[cut]);
    continue;
  }
  assert(clearanceMM > 0);
  if (pass) {
    assert(contact.B['X/near'] && contact.C['X/strip'] && contact.C['X/far']);
    group.passed++;
  } else assert.equal(stage, 'screen');
}
assert.deepEqual(isolated, {
  screen: {pairs: 120, passed: 109},
  cut: {pairs: 12, passed: 0},
  stress: {pairs: 16, passed: 16},
  holdout: {pairs: 93, passed: 93},
});
const rimRuns = shots.filter((r) => r.stage === 'screen' && r.rimSegments.join() === '1,2');
assert.equal(rimRuns.length, 24);
assert(rimRuns.every((r) => r.rim === 0.23 || r.pass));
assert.equal(rimRuns.filter((r) => !r.pass).length, 2);
console.log(isolated);
if (process.argv[2] === '--screen') {
  let i = 0;
  for await (const row of screen()) assert.deepEqual(row, shots[i++]);
  assert.equal(i, shots.length);
}
if (process.argv[2] === '--replay') {
  const ids = process.argv.length === 3 ? rooms.keys() : process.argv.slice(3).map(Number);
  for (const i of ids) {
    const {stage, ...record} = rooms[i];
    assert.deepEqual(JSON.parse(JSON.stringify(await room(record))), record);
    console.log('Reproduced room', i);
  }
}
