import assert from 'node:assert/strict';
import {parseMarbleC} from '../../papers/umc-course/engine/marblec-forward.mjs';
import {compileMarbleCToMarbly} from '../../papers/umc-course/engine/vertical-slices/compilers/marblec-to-marbly.mjs';
import {compileForwardMarbleCToMarbly} from './forward-compiler.mjs';
import {lessons, newRun} from './model.mjs';
import {upperTraces} from './reader-model.mjs';
const l = lessons.find((x) => x.id === 'jump');
for (const x of [0, 1]) {
  const r = newRun(l, [x]),
    t = upperTraces(r);
  assert.match(r.m.assembly, /JMP I/);
  assert(!r.m.assembly.includes('TGL'));
  assert.equal(t.source[1].statement, 'goto');
  assert.equal(t.source.at(-1).state.x, x);
  while (!r.done) r.step();
  assert.equal(r.observed.data, x);
}
for (const source of [
  'bit x=0; goto nowhere; halt();',
  'bit x=0; start: goto start; halt();',
  'bit x=0; if(x){goto done;} done: halt();',
  'bit x=0; a: a: halt();',
])
  assert.throws(() => parseMarbleC(source));
let compared = 0;
for (const old of lessons.filter((x) => x.source && x.id !== 'jump'))
  for (const input of old.inputs) {
    const source = old.source(input);
    assert.deepEqual(
      compileForwardMarbleCToMarbly(source, old.arch),
      compileMarbleCToMarbly(source, old.arch),
    );
    compared++;
  }
console.log(
  'Forward JMP: both states; 4 invalid control graphs rejected; ' +
    compared +
    ' old compiler cases byte-identical',
);
