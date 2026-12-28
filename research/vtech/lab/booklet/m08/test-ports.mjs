import assert from 'node:assert/strict';
import {m08Dynamics} from './dynamics.mjs';
import {rippleDynamics} from './ripple.mjs';
import {direct, newRun} from '../model.mjs';

// Observe exactly the same sites as the ideal run. Never use its
// transitions to drive the solver or time a release.
for (const kind of ['bit', 'inc', 'dec']) {
  const one = kind === 'bit';
  const lesson = direct.find((l) => l.direct === kind);
  const ports = ['A.left', 'A.right', ...(one ? [] : ['B.bowl', 'B.left', 'B.right'])];
  for (const cut of [null, ...ports]) {
    let witness = false;
    for (const [initial] of lesson.inputs) {
      const run = newRun(lesson, [initial]);
      const sim = one ? await m08Dynamics(initial, {cut}) : await rippleDynamics(initial, kind, {cut});
      try {
        for (let k = 0; k < (cut ? 1 : 8); k++) {
          if (run.done) run.admit();
          const path = [];
          while (!run.done) {
            const {site, out} = run.step().crossing;
            path.push((site ? 'B' : 'A') + (out ? '.right' : '.left'));
          }
          if (cut && !(cut === 'B.bowl' ? path.length > 1 : path.includes(cut))) continue;
          const t = sim.ticks;
          sim.drop();
          while (!sim.ready && sim.ticks - t < 6500) sim.step();
          const e = sim.events.at(-1);
          const actual = (one ? (sim.exit ? [{site: 0, ...sim.exit}] : []) : sim.crossings).map(
            ({site, out, tick}) => ({port: (site ? 'B' : 'A') + (out ? '.right' : '.left'), tick}),
          );
          const word = one ? sim.pose : sim.word;
          const pass =
            sim.ready &&
            word === run.observed.data &&
            e?.marble === k + 1 &&
            JSON.stringify(actual.map((x) => x.port)) === JSON.stringify(path);
          console.log(
            JSON.stringify({
              kind,
              cut,
              initial,
              k,
              path,
              actual,
              word,
              ready: sim.ready,
              ticks: sim.ticks - t,
              pass,
            }),
          );
          if (!cut) assert(pass);
          if (!pass) witness = true;
        }
      } finally {
        sim.dispose();
      }
    }
    if (cut) assert(witness, 'No failure after removing ' + cut);
  }
}
