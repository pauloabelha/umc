// Cross-check the two installed graphs independently of optimizer metadata.
// Compile the local B/C transfer tables and the observed arm into Lean.
// The proof is about these finite tables. JS callbacks and contact physics
// are outside Lean's trusted boundary.
import assert from 'node:assert/strict';
import {execFileSync} from 'node:child_process';
import {readFileSync} from 'node:fs';
import {makeLoop} from '../loop/assembly.mjs';
import {makeCompact} from '../compact/assembly.mjs';

const source = [
  readFileSync(new URL('Transport.lean', import.meta.url), 'utf8'),
  `
open Booklet.Transport

def contact (_ : String) (b c : Material) : Link := fun m =>
  some ⟨m.id, match m.material with | .B => b | .C => c⟩

theorem clearCons (id : String) {p : Path} (h : Clear p) :
    Clear (contact id .B .C :: p) := by
  intro f hf m
  cases hf with
  | head => cases m with | mk _ mat => cases mat <;> rfl
  | tail _ hg => exact h f hg m

theorem clearNil : Clear [] := by intro _ h; cases h
`,
];

function path(circuit, arm, marble, seen) {
  let id = 'A',
    out = arm;
  const route = new Map();
  for (;;) {
    seen.add(id + '.' + out);
    const next = circuit.next(id, out);
    assert.ok(next, 'Missing link at ' + id + '.' + out);
    id = next.component;
    if (id === 'A') {
      assert.equal(next.port, 'in');
      return route;
    }
    assert.equal(circuit.initialState(id), null);
    const key = id + '.' + next.port;
    assert(!route.has(key), 'Closed transport cycle at ' + key);
    const r = circuit.pass(id, marble, next.port);
    assert.equal(r.state ?? null, null);
    assert.deepEqual(r.marble, marble);
    route.set(key, r.marble.material);
    out = r.output;
  }
}

for (const [name, make, count] of [
  ['original', makeLoop, 6],
  ['compact', makeCompact, 1],
]) {
  const paths = {};
  for (const bit of [0, 1]) {
    const {circuit} = make({bit});
    assert.equal(circuit.initialState('A'), bit);
    const seen = new Set();
    for (const material of ['B', 'C']) {
      const m = Object.freeze({id: 'traveller', material});
      let pose = bit;
      for (let lap = 0; lap < 2; lap++) {
        const {output, state, marble} = circuit.pass('A', m, 'in', pose);
        assert.deepEqual(marble, m);
        assert.ok(state === 0 || state === 1);
        assert.ok(['left', 'right'].includes(output));
        source.push(
          `example (m : Marble) : rocker ${!!pose} () m = some (${!!state}, ${output === 'right'}) := rfl`,
        );
        const route = path(circuit, output, m, seen);
        const prev = (paths[output] ??= {})[material];
        if (prev) assert.deepEqual([...prev], [...route]);
        paths[output][material] = route;
        pose = state;
      }
      assert.equal(pose, bit);
    }
    const wheels = circuit.instances.filter((i) => i.component.name === 'FerryElevator');
    assert.equal(wheels.length, count);
    assert(wheels.every((i) => seen.has(i.id + '.out')));
    assert.equal(seen.size, circuit.connections.length);
    console.log(name, {bit, wheels: count, wires: seen.size});
  }
  source.push(`def ${name} : Bool → Path`);
  for (const arm of ['left', 'right']) {
    const {B, C} = paths[arm];
    assert.deepEqual([...B.keys()], [...C.keys()]);
    const links = [...B].map(([key, b]) => `contact ${JSON.stringify(key)} .${b} .${C.get(key)}`);
    source.push(`  | ${arm === 'right'} => [${links}]`);
  }
  source.push(`theorem ${name}Laps (m : Marble) (n : Nat) (b : Bool) :
    checkpoints rocker (wire (fun _ => ()) ${name}) n b () m = some (alternating m n b) := by
  apply Booklet.Transport.loop
  intro side
  cases side <;> unfold ${name} <;> repeat first | apply clearCons | exact clearNil
#print axioms ${name}Laps`);
}
assert.match(execFileSync('lean', ['--version'], {encoding: 'utf8'}), /version 4\.24\.0,/);
const audit = execFileSync('lean', ['-DwarningAsError=true', '--stdin'], {
  encoding: 'utf8',
  input: source.join('\n'),
  stdio: ['pipe', 'pipe', 'inherit'],
});
assert.equal(audit.match(/does not depend on any axioms/g)?.length, 9);
console.log(audit.trim());
