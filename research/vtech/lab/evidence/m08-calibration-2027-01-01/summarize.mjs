import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {gunzipSync} from 'node:zlib';
const rows=gunzipSync(readFileSync(new URL('receipts.jsonl.gz',import.meta.url))).toString().trim().split('\n').map(JSON.parse);
const baseline=JSON.parse(readFileSync(new URL('../m08/dynamics-receipt.json',import.meta.url))).rows;
const controls=rows.filter(r=>r.p.speed===0);
for(const q of controls){
 const {start,x,z}=q.p,old=baseline.find(r=>r.start===start&&r.x===x&&r.z===z&&r.i===q.i);
 const e=q.row;assert(old);assert.deepEqual([e.pose,e.out,e.tick,e.readyTick],[old.pose,old.exit,old.tick,old.readyTick]);
}
const labels=['position.x','position.y','position.z','velocity.x','velocity.y','velocity.z','spin.x','spin.y','spin.z','ready.s','exit.s'];
const values=r=>[...r.row.measurement.position,...r.row.measurement.velocity,...r.row.measurement.spin,r.row.readyTick/960,r.row.tick/960];
const results=[];
for(const old of [0,1]){
 const dev=rows.filter(r=>r.old===old&&r.pass&&r.p.split==='development');
 const held=rows.filter(r=>r.old===old&&r.p.split==='heldout');
 const bounds=labels.map((name,i)=>({name,min:Math.min(...dev.map(r=>values(r)[i])),max:Math.max(...dev.map(r=>values(r)[i]))}));
 const check=(r,b,i)=>r.pass&&values(r)[i]>=b.min&&values(r)[i]<=b.max;
 const coverage=bounds.map((b,i)=>({...b,covered:held.filter(r=>check(r,b,i)).length}));
 results.push({old,development:dev.length,heldout:held.length,
   jointCovered:held.filter(r=>bounds.every((b,i)=>check(r,b,i))).length,coverage});
}
assert.equal(rows.length,72);assert.equal(controls.length,24);
assert.equal(rows.filter(r=>r.pass).length,72);
assert.equal(results.reduce((n,r)=>n+r.jointCovered,0),10);
console.log(JSON.stringify({scope:'finite nominal simulated release fixture; not stock contract',requests:72,passed:72,exactHistoricalControls:24,results},null,2));
