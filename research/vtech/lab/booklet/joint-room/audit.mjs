// Lean checks the exported finite behavior and wiring. The projection
// from JavaScript and the fidelity of the mechanics remain trusted inputs.
import assert from 'node:assert/strict';
import {execFileSync} from 'node:child_process';
import {readFileSync} from 'node:fs';
import {roomParts} from '../../../papers/umc-course/engine/room-topology.mjs';
import {createJointRoom} from './bank.mjs';
import {jointRoom} from './contract.mjs';

const lean = [
  readFileSync(new URL('SharedReturns.lean', import.meta.url), 'utf8'),
  'open Booklet.SharedReturns',
  `example (s : Room) : actions {s with b := .atPart .tray, c := .atPart .tray} =
    [{s with b := leave .barrel, c := leave .barrel}] := rfl`,
];
const retained = new Set(roomParts.map((p) => p.id));
const marbles = [
  {id: 'b', material: 'B'},
  {id: 'c', material: 'C'},
];
const quote = (s) => JSON.stringify(s);

// Execute each isolated hidden assembly and check identity and quiescence.
// The complete installed map includes every root wire, both Y inputs and
// exactly the return bank selected by the actual installed instances.
function project(room) {
  const table = room.wires.map(({from, to}) => [
    from.startsWith(room.id + '.') ? from.split('.')[1] + '.out' : from,
    to.startsWith(room.id + '.') ? to.split('.')[1] + '.in' : to,
    [],
  ]);
  for (const child of room.children) {
    if (retained.has(child.id)) continue;
    assert.deepEqual(child.outputs, ['out']);
    for (const input of child.inputs) {
      for (const m of marbles) {
        const r = child.session().run({[input]: [m]});
        assert(r.ready && r.outputs.out.length === 1 && r.outputs.out[0] === m);
        assert.deepEqual(r.state, child.initialState());
      }
      const bank = child.kind === 'Powered return' ? [child.id] : [];
      table.push([child.id + '.' + input, child.id + '.out', bank]);
    }
  }
  assert.equal(new Set(table.map(([from]) => from)).size, table.length);
  return table;
}

function checkContacts(room) {
  const child = (key) => room.children.find((c) => c.id === key);
  for (const [id, sink] of Object.entries({
    X: 'strip',
    S0: 's0',
    S1: 's1',
    C: 'cPhase',
    H: 'hPhase',
    D: 'bit',
  })) {
    const node = child(id),
      field = {C: 'cPhase', H: 'hPhase', D: 'data'}[id];
    for (const m of marbles)
      for (const pose of field ? [0, 1] : [0]) {
        const initial = node.initialState();
        if (field) initial.value = pose;
        const r = node.session(initial).run({in: [m]});
        const filled = Object.entries(r.outputs).filter(([, tokens]) => tokens.length);
        assert.equal(filled.length, 1);
        const [[out, bag]] = filled;
        assert(r.ready && bag.length === 1 && bag[0] === m);
        if (field) assert([0, 1].includes(r.state.value));
        else assert.deepEqual(r.state, initial);
        const state = (value) => (field ? `{s with ${field} := ${!!value}}` : 's');
        const control = m.material === 'C';
        const p = {
          'X.control': 'control',
          'X.helper': 'helper',
          'C.return': 'cBack',
          'C.exit': 'cExit',
          'H.data': 'hData',
          'H.return': 'hBack',
          'D.left': 'left',
          'D.right': 'right',
          'S0.control': 'c0',
          'S1.control': 'c1',
          'S0.helper': 'b0',
          'S1.helper': 'b1',
        }[id + '.' + out];
        assert(p);
        lean.push(
          `example : Sink.name .${sink} = ${quote(id + '.in')} := rfl`,
          `example : Port.name .${p} = ${quote(id + '.' + out)} := rfl`,
          `example (s : Room) : contact (put ${state(pose)} ${control} (.atPart .${sink})) ${control} =
           some (put ${state(r.state.value)} ${control} (leave .${p})) := rfl`,
        );
      }
  }

  // The tray retains the first arrival. Both input orders discharge the pair.
  const barrel = child('B');
  for (const [a, b] of [marbles, [...marbles].reverse()]) {
    const initial = barrel.initialState();
    initial.children['B/tray'].held = [];
    const session = barrel.session(initial);
    const first = session.run({in: [a]});
    assert(!first.outputs.out.length && first.state.children['B/tray'].held[0] === a);
    const second = session.run({in: [b]});
    assert(second.ready && second.outputs.out.length === 2);
    assert(second.outputs.out.includes(a) && second.outputs.out.includes(b));
    assert.deepEqual(second.state, initial);
  }
}

for (const [name, paired, swapped] of [
  ['single', false, false],
  ['paired', true, false],
  ['swapped', true, true],
]) {
  let table;
  for (const bit of [0, 1]) {
    const rig = await createJointRoom({bit, paired, swapped});
    try {
      const room = jointRoom(bit, rig.routes, rig.topology);
      const {D, H, C, B} = room.initialState().children;
      assert.deepEqual([D.value, H.value, C.value], [bit, 1, 1]);
      assert.deepEqual(
        B.children['B/tray'].held.map((m) => m.material),
        ['B'],
      );
      if (!table) {
        table = project(room);
        if (!paired) checkContacts(room);
      } else assert.deepEqual(project(room), table);
      assert.equal(rig.tick, 0);
    } finally {
      rig.dispose();
    }
  }
  const links = table.map(([a, b, banks]) => `(${quote(a)}, ${quote(b)}, [${banks.map(quote)}])`);
  lean.push(
    `def ${name}Links : Table := [${links.join(',\n')}]`,
    `theorem ${name}Wiring (p : Port) :
      resolve ${name}Links 12 p.name = some ((destination p).name, bank ${paired} p) := by
      cases p <;> decide +kernel
#print axioms ${name}Wiring`,
  );
}
assert.match(execFileSync('lean', ['--version'], {encoding: 'utf8'}), /version 4\.24\.0,/);
const audit = execFileSync('lean', ['-DwarningAsError=true', '--stdin'], {
  encoding: 'utf8',
  input: lean.join('\n'),
  stdio: ['pipe', 'pipe', 'inherit'],
});
assert.equal(audit.match(/does not depend on any axioms/g)?.length, 6);
console.log(audit.trim());
