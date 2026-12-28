import assert from 'node:assert/strict';
import {board} from './board.mjs';
import {makeLoop} from '../loop/assembly.mjs';
import {circuits, expected} from '../../../papers/umc-course/primitives/two-bit.mjs';

// Retain each physical-pose bit in its named instance between independent
// launches. Test exactly the branch that owns the carry/borrow connection.
let calls = 0;
for (const kind of ['bit', 'inc', 'dec']) {
  const single = kind === 'bit';
  for (let initial = 0; initial < (single ? 2 : 4); initial++) {
    const {circuit: c, connections} = board(kind, initial);
    const retained = new Map(c.instances.map((i) => [i.id, c.initialState(i.id)]));
    if (kind === 'inc') {
      const closed = makeLoop({bit: initial, counter: true});
      assert.deepEqual(connections, closed.connections.slice(1, 3));
      for (const id of ['A', 'B', 'B-bowl']) {
        const local = c.bodies().filter((b) => b.id.startsWith(id + '/'));
        assert.deepEqual(
          local,
          closed.circuit.bodies().filter((b) => b.id.startsWith(id + '/'))
        );
      }
    }
    assert.equal(connections.length, single ? 0 : 2);
    let word = initial;
    for (let n = 0; n < 8; n++) {
      const marble = {id: 'B-' + n},
        high = retained.get('B');
      const events = [];
      let id = 'A',
        entry = 'in',
        exit = null;
      for (let depth = 0; depth < 3; depth++) {
        const p = c.pass(id, marble, entry, retained.get(id));
        assert.equal(p.marble.id, marble.id);
        events.push([id, p.output]);
        if (p.state !== undefined) retained.set(id, p.state);
        const next = c.next(id, p.output);
        if (!next) {
          const index = (id === 'A' ? 0 : 3) + Number(p.output === 'right');
          exit = single ? -2 : circuits[kind].wire[index];
          break;
        }
        id = next.component;
        entry = next.port;
      }
      const ref = single ? {value: 1 - word, exit: -2} : expected(kind, word);
      assert.equal(exit, ref.exit);
      assert.equal(retained.get('A') + 2 * (retained.get('B') ?? 0), ref.value);
      if ((word ^ ref.value) & 2)
        assert.deepEqual(
          events.map((e) => e[0]),
          ['A', 'B-bowl', 'B']
        );
      else {
        assert.equal(events.length, 1);
        assert.equal(retained.get('B'), high);
      }
      word = ref.value;
      calls++;
    }
  }
}
console.log(calls + ' retained M-08 calls on Bit, INC and DEC agree with their contracts');
