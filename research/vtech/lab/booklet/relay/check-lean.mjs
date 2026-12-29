// Check the live sockets against the one-helper room. Append examples in
// memory so the pinned Lean source is neither edited nor shadowed by an olean.
import assert from 'node:assert/strict';
import {execFileSync} from 'node:child_process';
import {readFileSync} from 'node:fs';
import {tmpdir} from 'node:os';
import {relayEdges} from './wiring.mjs';

const source = new URL('../../../../shared-toggle/universality/Relay.lean', import.meta.url);
const places = {
  D: 'mouth',
  B1: 'barrelA',
  B2: 'barrelB',
  X1: 'afterA',
  X2: 'afterB',
  S0: '(arm false)',
  S1: '(arm true)',
  0: '(out 0)',
  1: '(out 1)',
  Lexit: '(out 2)',
};
const outlets = [
  'S.out',
  'L.out',
  'B1.out',
  'B2.out',
  'D.left',
  'D.right',
  ...['S0', 'S1', 'X1', 'X2'].flatMap((id) => [id + '.control', id + '.helper']),
];
assert.deepEqual(relayEdges.map(([from]) => from).sort(), outlets.sort());

const examples = [];
function check(goal) {
  examples.push(`example : ${goal} := by decide`);
}

for (const [from, to] of relayEdges) {
  const [site, port] = from.split('.');
  const [dest] = to.split('.');
  assert(Object.hasOwn(places, dest) && to === dest + '.in', to);
  const here = places[site],
    next = places[dest];
  // Lean stores the next side, the complement of the displayed rocker pose.
  for (const bit of [false, true]) {
    if (site === 'S' || site === 'L') {
      for (const pending of [false, true]) {
        const home = pending ? 'afterB' : 'barrelA';
        check(`start ${site === 'L'} ${bit} ${pending} = ⟨${next}, ${home}, ${bit}⟩`);
      }
    } else if (port === 'out') {
      for (const priority of [false, true]) {
        check(`tick ⟨${here}, ${here}, ${bit}⟩ ${priority} = some ⟨${next}, ${next}, ${bit}⟩`);
      }
    } else if (site === 'D') {
      if ((port === 'right') !== bit) continue;
      for (const who of ['control', 'helper']) {
        check(`advance ${here} .${who} ${bit} = some (${next}, ${!bit})`);
      }
    } else {
      check(`advance ${here} .${port} ${bit} = some (${next}, ${bit})`);
    }
  }
}

assert.equal(examples.length, 36);
const options = {cwd: tmpdir(), encoding: 'utf8'};
assert.match(execFileSync('lean', ['--version'], options), /version 4\.24\.0,/);
const audit = execFileSync('lean', ['-DwarningAsError=true', '--stdin'], {
  ...options,
  input: [readFileSync(source, 'utf8'), 'open MarbleRelay MarbleRelay.Place', ...examples].join('\n'),
});
for (const name of ['alternates', 'check', 'sound', 'relay']) {
  assert(audit.includes(`'MarbleRelay.${name}' does not depend on any axioms`), audit);
}
console.log(`Lean checked ${relayEdges.length} relay wires in ${examples.length} examples.`);
