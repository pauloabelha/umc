import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';

const read=filename=>JSON.parse(readFileSync(filename,'utf8')).trials;
const base=read(process.argv[2]), sides=read(process.argv[3]);
assert.equal(base.length,4);
assert.equal(sides.length,2);
const misses=trial=>trial.sweep.filter(r=>!r.pass);
for(const trial of base) {
  assert.equal(trial.pass,false);
  const fail=misses(trial);
  assert.equal(fail.length,2+Number(!trial.trimFloor)+2*Number(!trial.trimRails));
  assert.equal(fail.filter(r=>r.reason==='overlap').length,fail.length);
  assert.equal(trial.witnesses.floorAtBottom>0,trial.trimFloor);
  assert.equal(trial.witnesses.shaftAt45>0,trial.trimRails);
}
const [untrimmed,trimmed]=sides;
assert.equal(untrimmed.trimSides,false);
assert.equal(trimmed.trimSides,true);
assert.deepEqual(misses(untrimmed).map(r=>r.b),['tray-side--1','tray-side-1']);
assert.equal(trimmed.sweep.length,64);
assert.equal(trimmed.side.length,32);
assert.ok(trimmed.sweep.every(r=>r.pass&&r.minCertificate>=.0001));
assert.ok(trimmed.side.every(r=>r.pass&&r.gap>=.0001));
assert.equal(trimmed.pass,true);
console.log('Both isolated geometry controls and all 96 nominal candidate pairs verified.');
