import {readFileSync} from 'node:fs';
import {gunzipSync} from 'node:zlib';
import assert from 'node:assert/strict';
const rows=gunzipSync(readFileSync(new URL('./receipts.jsonl.gz',import.meta.url))).toString().trim().split('\n').map(JSON.parse);
assert.equal(rows.length,72);
const norm2=x=>x.reduce((s,v)=>s+v*v,0);
// Uniform solid sphere in this Rapier model, not measured toy inertia.
const head=s=>(norm2(s.velocity)+.4*.011**2*norm2(s.spin))/(2*9.81);
const gain=r=>head(r.output)-head(r.input);
const loss=r=>r.input.position[1]-r.output.position[1]-gain(r);
const bounds=x=>x.length?[Math.min(...x),Math.max(...x)]:null;
const groups=[];
for(const component of [...new Set(rows.map(x=>x.component))]){
 const group=rows.filter(r=>r.component===component);
 const ok=group.filter(r=>r.status==='exited');
 const train=ok.filter(r=>r.speed!==.4),validation=group.filter(r=>r.speed===.4);
 const gainRange=bounds(train.map(gain)),lossRange=bounds(train.map(loss));
 const hold=validation.filter(r=>r.status==='exited');
 const inside=(v,r)=>r!==null&&r[0]<=v&&v<=r[1];
 groups.push({component,samples:group.length,exits:ok.length,
  outcomes:Object.fromEntries([...new Set(group.map(r=>r.status))].map(x=>[x,group.filter(r=>r.status===x).length])),
  trainingExits:train.length,testExits:hold.length,testSamples:validation.length,
  headGainTraining:gainRange,passiveLossHeadTraining:lossRange,
  testWithinGain:hold.filter(r=>inside(gain(r),gainRange)).length,
  testWithinLoss:hold.filter(r=>inside(loss(r),lossRange)).length,
  outputSpeedAllExits:bounds(ok.map(r=>Math.sqrt(norm2(r.output.velocity))))});
}
console.log(JSON.stringify({scope:'finite nominal simulation samples; not a certified enclosure',groups},null,2));
