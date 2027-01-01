import assert from 'node:assert/strict';
import {liftPlan,cycleLiftBound} from '../src/mechanics/height-plan.js';
// A synthetic closed walk checks translation cancellation on port offsets.
const e=[{id:'AB',from:{component:'A',height:0},to:{component:'B',height:2}},
{id:'BA',from:{component:'B',height:1},to:{component:'A',height:2}}];
assert.deepEqual(cycleLiftBound(e,{liftHeight:1}),{rise:3,lifts:3});
for(let k=-5;k<=5;k++)assert(liftPlan(e,{A:0,B:k},{liftHeight:1}).total>=3);
assert.equal(liftPlan(e,{A:0,B:-1},{liftHeight:1}).total,3);
assert.throws(()=>cycleLiftBound([e[0]],{liftHeight:1}));
assert.throws(()=>liftPlan(e,{A:0},{liftHeight:1}));
assert.equal(liftPlan([{...e[0],powered:false}],{A:0,B:0},{liftHeight:1}).feasible,false);
assert.equal(liftPlan(e,{A:0,B:-1},{liftHeight:1,reserve:.1}).total,5);
assert.equal(cycleLiftBound(e,{liftHeight:1,reserve:.1}).lifts,4);
