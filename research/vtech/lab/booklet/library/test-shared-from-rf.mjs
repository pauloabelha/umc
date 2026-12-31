// Verify the reverse substitution by actually running all six nested Shared
// Bits. The observer sees the RF calls but never chooses a successor.
import assert from 'node:assert/strict';
import {sharedFromRF} from './shared-from-rf.mjs';
import {VTechBuilder} from './physical-plan.mjs';

const data = ['00','01','10','11'];
const flags = ['00','11'];
const read = xy => Number(xy[0]!==xy[1]);
const caller = {id:'request',material:'C'};
const byPose = new Map();
const examples = new Map();
const cuts = new Map();
let rows = 0, calls = 0;
const poses = state => ['T','P','Q'].map(id => {
  const pair=state.children[id].children;
  return ['X','Y'].map(k => pair[id+'/'+k].children[id+'/'+k+'/D'].value).join('');
});
const residents = s => s.held ?? Object.values(s.children).flatMap(residents);
for (const t of data) for (const p of flags) for (const q of flags) {
  const node=sharedFromRF(t,p,q);
  byPose.set(t+p+q, node.initialState());
}
for (const t of data) for (const p of flags) for (const q of flags) {
  const node=sharedFromRF(t,p,q);
  for (const word of ['SLLS','LSSL']) {
    const run=new VTechBuilder(node).semantic();
    const held=residents(run.state);
    assert.equal(held.length,6);
    for (const inlet of word) {
      const [before,p0,q0]=poses(run.state).map(read);
      assert.deepEqual([p0,q0],[0,0]);
      const result=run.run({[inlet]:[caller]});
      assert(result.ready);
      const out=Object.values(result.outputs).flat();
      assert.equal(out.length,1);
      assert.strictEqual(out[0],caller);
      assert.equal(residents(run.state).length,6);
      residents(run.state).forEach((b,i)=>assert.strictEqual(b,held[i]));
      const [after,p1,q1]=poses(run.state).map(read);
      assert.deepEqual([after,p1,q1],[before^1,0,0]);
      assert.deepEqual(run.state,byPose.get(poses(run.state).join('')));
      const exit=node.outputs.find(p=>result.outputs[p].length);
      assert.equal(exit,inlet==='L'?'Lexit':String(after));
      const steps=result.paths.filter(w=>w.token===caller && /^[TPQ]\.(READ|FLIP)$/.test(w.to)).map(w=>w.to);
      const change=['T.FLIP','P.READ'];
      const pair=['P.FLIP','Q.FLIP','Q.READ'];
      assert.deepEqual(steps,inlet==='L'?change:[...pair,...change,...pair,'T.READ']);
      const key=inlet+before, example={inlet,before,after,exit,steps};
      if (examples.has(key)) assert.deepEqual(examples.get(key),example);
      examples.set(key,example);
      calls++;
    }
    rows++;
  }
  for (const inlet of ['S','L']) {
    const result=node.session().run({[inlet]:[caller]});
    for (const wire of result.paths) if (!cuts.has(wire.from))
      cuts.set(wire.from,()=>node.session().run({[inlet]:[caller]},{cut:wire.from}));
  }
}
const wires=sharedFromRF().wires.map(w=>[w.from,w.to]);
for (const [from] of wires) assert(cuts.has(from),from);
for (const [from,run] of cuts) assert.throws(run,/Disconnected output/,from);
assert.equal(examples.size,4);
assert.equal(rows,32);
console.log(JSON.stringify({rows,calls,cuts:cuts.size,wires,examples:['S0','S1','L0','L1'].map(k=>examples.get(k))}));
