import assert from 'node:assert/strict';
import {b01Fixture} from './source-b01-fixture.mjs';
import {planB01Supports} from './structural-stack-planner.mjs';
import {partProjection} from './bound-scene.mjs';
const fixture=b01Fixture(),parts=fixture.assembly.scene();
// Shift the whole estimated route exactly two levels relative to base.
const move=p=>({...p,position:p.position.map((x,i)=>x+(i===1?.12:0)),geometry:p.geometry.map(b=>({...b,position:b.position.map((x,i)=>x+(i===1?.12:0))}))});
const raised=parts.map(move),result=planB01Supports(raised);
assert.equal(result.columns,3);assert.equal(result.supports.length,6);assert.equal(result.modelSeatMates,9);assert.equal(result.modelBaseMates,1);assert.equal(result.plates.length,2);
assert.equal(result.coarseNonmateConflicts.length,0);assert.equal(result.stockFitCertified,false);assert.equal(result.modelSupportCertified,false);
for(const p of [...raised,...result.supports,...result.plates])assert.ok(partProjection(p).cells.size>0);
assert.throws(()=>planB01Supports(raised,{baseY:.3}),/below base/);
assert.throws(()=>planB01Supports(raised,{baseY:.01}),/Off support/);
console.log(JSON.stringify({activeLeaves:raised.length,columns:result.columns,blocks:result.supports.length,basePlates:result.plates.length,mounts:result.modelSeatMates,baseMates:result.modelBaseMates,coarseConflictCount:result.coarseNonmateConflicts.length,stockFitCertified:false}));
