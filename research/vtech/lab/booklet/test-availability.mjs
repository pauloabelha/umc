import assert from 'node:assert/strict';
import {layersFor} from './availability.mjs';
import {lessons, newRun} from './model.mjs';
import {content, mechanismText} from './reader-content.mjs';
import {upperTraces} from './reader-model.mjs';

const problem = {...lessons.find((l) => l.id === 'direct-dec'), id: 'direct-problem'};
const pages = new Set();
let inputs = 0;
for (const lesson of [...lessons, problem]) {
  const {id} = lesson;
  pages.add(id);
  for (const input of lesson.inputs) {
    const run = newRun(lesson, input);
    const upper = lesson.direct ? 'absent' : 'ready';
    const active = run.net.kind === 'ordinary-rockers' || lesson.direct === 'shared';
    assert.deepEqual(
      layersFor(id, run, upperTraces(run)),
      {
        source: upper,
        isa: upper,
        umc: 'ready',
        native: 'ready',
        physics: active ? 'candidate' : 'open',
      },
      id,
    );
    inputs++;
  }
}

for (const id of ['simple-loop', ...Object.keys(mechanismText)]) {
  pages.add(id);
  assert.deepEqual(
    layersFor(id, null),
    {
      source: 'absent',
      isa: 'absent',
      umc: 'absent',
      native: 'ready',
      physics: 'candidate',
    },
    id,
  );
}
assert.deepEqual(pages, new Set([...Object.keys(content), ...Object.keys(mechanismText)]));
console.log(`PASS layer availability across ${pages.size} lessons and ${inputs} circuit inputs`);
