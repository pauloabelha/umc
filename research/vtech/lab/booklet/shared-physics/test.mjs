// Execute one experiment group. Raw output is JSON Lines, one row per retained world.
import {createInterface} from 'node:readline';
import assert from 'node:assert/strict';
import {
  createSharedPhysics,
  createBranchPhysics,
  createPhasePhysics,
  createRoomPhysics,
  createPoweredRoomPhysics,
  phaseBoard,
  branchBoard,
} from './index.mjs';

const modes = {
  pair: createSharedPhysics,
  phase: createPhasePhysics,
  branch: createBranchPhysics,
  room: createRoomPhysics,
  powered: createPoweredRoomPhysics,
};
async function run(mode, options, requests, offsets = [0]) {
  const rig = await modes[mode](options);
  try {
    const room = mode === 'powered' || mode === 'room';
    if (room) {
      assert.equal(rig.canDrop('C', 'S'), false);
      assert.equal(rig.canDrop('C', 'L'), false);
      assert.equal(rig.canDrop('B', 'helper'), true);
      if (mode === 'powered') {
        const motors = rig.snapshot().mechanisms;
        assert.equal(motors.length, 58 - Number(!!options.cut?.includes('-lift')));
        assert.equal(new Set(motors.map((m) => m.id)).size, motors.length);
      }
    }
    for (const [i, req] of [...requests].entries()) {
      const m = room ? (req === 'h' ? 'B' : 'C') : req;
      const inlet = room ? (req === 'h' ? 'helper' : req) : 'in';
      if (room) assert.equal(rig.canDrop(m, inlet), true);
      rig.drop(m, inlet, offsets[i % offsets.length]);
      if (room) assert.equal(rig.canDrop('C', 'L'), false);
      while (rig.status === 'running') rig.step();
      if (rig.status === 'fail') break;
    }
    const row = {mode, options, requests, offsets, history: rig.history};
    console.log(JSON.stringify(row));
    return row.history;
  } finally {
    rig.dispose();
  }
}
// Early records wrote null for an unobserved aperture. Later ones omit that optional field.
const canonical = (history) =>
  JSON.parse(
    JSON.stringify(history, (key, value) => (key === 'exit' && value === null ? undefined : value)),
  );
const which = process.argv[2] ?? 'smoke';
switch (which) {
  case 'verify': {
    for await (const line of createInterface({input: process.stdin})) {
      const row = JSON.parse(line);
      if (process.argv[3] && row.mode !== process.argv[3]) continue;
      const actual = await run(row.mode, row.options, row.requests, row.offsets);
      assert.deepEqual(canonical(actual), canonical(row.history));
    }
    break;
  }
  case 'smoke':
  case 'validate': {
    for (const mode of ['pair', 'branch', 'phase'])
      for (const bit of [0, 1])
        for (const offset of which === 'smoke' ? [0] : [0, 0.0125, -0.0125, 0.0375, -0.0375]) {
          const requests =
            mode === 'branch' ? 'CCBCBBBCCBCCB' : bit ? 'CBCBBCCBCBBCBCBC' : 'BCBCCBBCBCCBCBCB';
          const h = await run(mode, {bit}, which === 'smoke' ? requests.slice(0, 4) : requests, [
            offset,
            -offset,
          ]);
          assert.equal(h.at(-1).status, 'pass');
        }
    if (which === 'smoke')
      for (const bit of [0, 1]) {
        const h = await run('powered', {bit}, 'hSS');
        assert.deepEqual(
          h.map((s) => s.status),
          ['waiting', 'pass', 'pass'],
        );
        assert.deepEqual(
          h.map((s) => s.word),
          [bit, 1 - bit, bit],
        );
        assert.deepEqual(
          h.map((s) => s.exit),
          [null, String(1 - bit), String(bit)],
        );
        assert.ok(h.every((s) => s.held && s.settled));
      }
    break;
  }
  case 'cuts': {
    for (const [mode, board] of [
      ['phase', phaseBoard],
      ['branch', branchBoard],
    ]) {
      for (const cut of [...board.edges.map((e) => e.from), null]) {
        const bit = Number(cut === 'D.left' || !!cut?.startsWith('S0'));
        const req = mode === 'phase' ? 'BC' : cut?.endsWith('helper') ? 'B' : 'C';
        const h = await run(mode, {bit, cut, fieldOff: !cut}, req);
        assert.equal(h.at(-1).status, 'fail');
      }
    }
    break;
  }
  case 'pair':
    for (const width of [0.8, 0.9, 1])
      for (const gap of [0.6, 0.64])
        for (const drop of [0.15, 0.3, 0.45])
          for (const nearShift of [0, 0.2, 0.4, 0.6])
            await run('pair', {settings: {width, drop, gap, nearShift}}, 'BCCBCBBC');
    break;
  case 'branch':
    for (const gap of [0.56, 0.6, 0.64])
      for (const lateral of [0.15, 0.225, 0.3])
        for (const nearShift of [0.4, 0.6])
          for (const bit of [0, 1])
            for (const m of 'BC')
              await run('branch', {bit, settings: {gap, lateral, forward: 0.2, nearShift}}, m);
    break;
  case 'phase':
    for (const advance of [0.6, 0.9, 1.2])
      for (const below of [0, 0.2, 0.4]) await run('phase', {settings: {advance, below}}, 'BCCB');
    break;
  case 'room':
    for (const seam of [-0.003, 0, 0.003])
      for (const clearance of [0, 0.003, 0.006])
        for (const bit of [0, 1]) {
          const h = await run('room', {bit, settings: {clearance, seam}}, 'hSSL');
          assert.deepEqual(
            h.map((s) => s.status),
            ['waiting', 'pass', 'pass', 'fail'],
          );
          assert.equal(h[3].exit, null);
          assert.match(h[3].cause, /Open returns/);
        }
    break;
  case 'blind':
  case 'repeat': {
    const requests = which === 'blind' ? 'hL' : 'hLLSS';
    for (const bit of [0, 1]) {
      const [load, ...calls] = await run('powered', {bit}, requests);
      assert.equal(load.status, 'waiting');
      assert.equal(calls.length, requests.length - 1);
      let expected = bit;
      for (const call of calls) {
        expected = 1 - expected;
        assert.equal(call.status, 'pass');
        assert.equal(call.exit, call.inlet === 'L' ? 'Lexit' : String(expected));
        assert.equal(call.word, expected);
        assert.deepEqual(call.phase, {C: 1, H: 1});
        assert.ok(call.held && call.settled);
      }
    }
    break;
  }
  case 'powered': {
    const [bit, requests = 'hLL', options = '{}'] = process.argv.slice(3);
    await run('powered', {bit: Number(bit), ...JSON.parse(options)}, requests);
    break;
  }
  default:
    throw Error('Unknown group ' + which);
}
