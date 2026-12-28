// Compare the executable quotient with the installed graph. A lap boundary
// here is the next observed A contact, independent of hidden travel time.
import assert from 'node:assert/strict';
import {createHash} from 'node:crypto';
import {startAt, describe} from './index.mjs';
import {lessons, newRun} from '../model.mjs';
import {simpleExperiment} from '../loop/simple.mjs';
import {planChapter} from './optimize.mjs';
import {makeLoop} from '../loop/assembly.mjs';
const token = (material) => ({id: 'probe', material});
const receipt = (d) => console.log(JSON.stringify(d));
const summary = (id, r) => ({
  id,
  ...(r.protected
    ? {protected: r.protected}
    : {
        before: r.before,
        planned: r.planned,
        removed: r.removed,
        added: r.added,
        paths: r.routes.length,
        signature: createHash('sha256').update(r.signature).digest('hex'),
      }),
});

function observe(node, port, m, repeat, lap) {
  const events = [],
    exits = [],
    steps = [];
  let state = port ? node.initialState() : startAt(node, 'elevator.in', m);
  for (let i = 0; i < repeat; i++) {
    let n = 0;
    for (;;) {
      const r = node.step(!n && port && (!lap || !i) ? {[port]: [m]} : {}, state);
      state = r.state;
      assert(++n < 10000);
      for (const event of r.events) {
        if (['A', 'B', 'elevator', 'X/strip'].includes(event.id)) {
          assert.equal(event.token.id, m.id);
          events.push([event.id, event.output, event.after.value, event.token.material]);
        }
      }
      for (const [name, bag] of Object.entries(r.outputs))
        for (const marble of bag) {
          assert.deepEqual(marble, m);
          exits.push(name);
        }
      if (lap ? r.events.some((e) => e.id === lap) : r.ready) break;
    }
    steps.push(n);
  }
  return {events, exits, steps};
}

const extra = ['simple-loop', 'merge', 'magnetic', 'barrel', 'direct-problem'];
const chapters = [...extra, ...lessons.map((l) => l.id)];
for (const id of chapters) {
  const l = lessons.find((l) => l.id === (id === 'direct-problem' ? 'direct-dec' : id));
  const program = l && !l.direct;
  const cases = !l ? [[]] : program && !process.argv.includes('--all') ? [l.example] : l.inputs;
  for (const [i, input] of cases.entries()) {
    if (process.env.OPT_SHARDS && i % Number(process.env.OPT_SHARDS) !== Number(process.env.OPT_INDEX))
      continue;
    const run = l ? newRun(l, input) : null;
    const root = describe(run, id, id === 'simple-loop' ? simpleExperiment() : undefined);
    const plan = planChapter(root, id);
    if (!i) receipt(summary(id, plan));
    if (plan.protected) {
      assert.equal(plan.node, root);
      continue;
    }
    if (program || root.children.some((n) => n.kind === 'Shared bit')) {
      // Initial programs have one external C. Compare all data and phase
      // bits with the UMC execution. Private B marbles remain in their rooms.
      if (program && !process.argv.includes('--programs') && !process.argv.includes('--all')) continue;
      let state = plan.node.initialState();
      const C = token('C');
      for (let j = 0; j < (program ? 1 : 6); j++) {
        const port =
          root.inputs.length === 1
            ? 'in'
            : j % 3 === 2
              ? root.inputs.find((p) => p !== input[1])
              : input[1];
        if (j) run.admit(port);
        while (!run.done) run.step();
        let steps = 0;
        const outputs = [];
        for (;;) {
          const r = plan.node.step(steps ? {} : {[port]: [C]}, state);
          state = r.state;
          for (const [exit, tokens] of Object.entries(r.outputs))
            for (const t of tokens) {
              assert.deepEqual(t, C);
              outputs.push(exit);
            }
          assert(++steps < 1000000);
          if (r.ready) break;
        }
        const expected = program
          ? 'halt'
          : l.direct === 'decjz'
            ? ['decremented', 'zero'][-2 - run.net.cursor]
            : [
                'inc-done',
                'overflow',
                l.direct === 'fixed-counter' ? 'zero' : 'underflow',
                l.direct === 'fixed-counter' ? 'dec' : 'dec-done',
              ][-2 - run.net.cursor];
        assert.deepEqual(outputs, [expected]);
        const bits = Array.from(run.net.bits, (q, k) => {
          const key = 'R' + k;
          const actual = state.children[key]?.children[key + '/D'].value ?? 1 - run.n.initial[k];
          assert.equal(actual, 1 - q);
          return actual;
        });
        receipt({
          id,
          input,
          port,
          outputs,
          steps,
          ready: true,
          bits: Buffer.from(bits).toString('base64'),
        });
      }
      continue;
    }
    const simple = id === 'simple-loop',
      lap = simple ? 'elevator' : root.outputs.length ? null : 'A';
    const repeat = lap ? 17 : 8;
    for (const port of simple ? [null] : root.inputs)
      for (const material of ['B', 'C']) {
        const m = token(material);
        const actual = observe(root, port, m, repeat, lap),
          reduced = observe(plan.node, port, m, repeat, lap);
        assert.deepEqual(actual.events, reduced.events);
        assert.deepEqual(actual.exits, reduced.exits);
        if (lap) assert.equal(actual.events.filter((e) => e[0] === lap).length, repeat);
        else assert.equal(actual.exits.length, repeat);
        if (id === 'direct-loop') {
          const old = makeLoop({bit: input[0]}).circuit.contract({entries: {drop: 'funnel.drop'}});
          assert.deepEqual(observe(old, port, m, repeat, lap).events, actual.events);
        }
        receipt({id, input, port, material, ...actual, reducedSteps: reduced.steps});
      }
  }
}
