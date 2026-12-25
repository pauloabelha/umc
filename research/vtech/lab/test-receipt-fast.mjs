import assert from 'node:assert/strict';
import {mkdtempSync,readFileSync,writeFileSync,rmSync} from 'node:fs';
import {tmpdir} from 'node:os';
import {join} from 'node:path';
import {ValidatedFibonacciFast} from './receipt-fast.mjs';
import {randomOrder,equalBits} from './one-barrel-net.mjs';
import {performance} from 'node:perf_hooks';
const dir=process.argv[2]??'certificates';
const start=performance.now(),fast=new ValidatedFibonacciFast(dir),warmMs=performance.now()-start;
let visits=0,zoom=0,nonzero=0;
for(let i=0;i<57;i++){
 const a=fast.snapshotAt(i);if(a.debt>0)nonzero++;
 const result=fast.zoom(i,null);assert.ok(equalBits(result.state.stages,fast.snapshotAt(i+1).stages));visits+=result.visits;
 for(let j=0;j<3;j++){
  const actual=fast.zoom(i,1+31*i+j);assert.ok(equalBits(actual.state.bits,fast.snapshotAt(i+1).bits));zoom+=actual.visits;
 }
}
assert.equal(visits,133420);assert.ok(nonzero>0);
const changed=fast.snapshotAt(5);changed.bits[0]^=1;assert.throws(()=>fast.lookup(changed),/Unknown/);
const changedResidual=fast.snapshotAt(5);changedResidual.stages[0]=(changedResidual.stages[0]+1)%3;assert.throws(()=>fast.lookup(changedResidual),/Unknown/);
const altered=mkdtempSync(join(tmpdir(),'umc-fast-mutated-'));
try{
 const graph=JSON.parse(readFileSync(join(dir,'circuit.json'),'utf8'));graph.wire[0]=-3;
 writeFileSync(join(altered,'circuit.json'),JSON.stringify(graph));
 assert.throws(()=>new ValidatedFibonacciFast(altered),/Unvalidated artifact/);
}finally{rmSync(altered,{recursive:true,force:true});}
const timed=performance.now();for(let i=0;i<57;i++)fast.step();const fastMs=performance.now()-timed;
const final=fast.snapshot(),m=fast.meter;assert.equal(final.cursor,-2);assert.equal(m.visits,133420);assert.equal(m.charge,933940);assert.equal(m.raw+m.debt,m.charge);
assert.throws(()=>fast.step(),/Unknown/);
console.log(JSON.stringify({warmMs,fastMs,checkedCheckpoints:57,nonzeroResidualCheckpoints:nonzero,alternateZoomTraversals:171,alternateZoomLeafVisits:zoom,telemetry:m},null,2));
