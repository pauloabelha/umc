import assert from 'node:assert/strict';
import { readFileSync, writeFileSync, mkdtempSync, rmSync, symlinkSync } from 'node:fs';
import { spawnSync } from 'node:child_process';
import { tmpdir } from 'node:os';
import { join, resolve } from 'node:path';

const repo = resolve(process.argv[2]);
const archived = join(repo, 'research/shared-toggle/tall-lift');
const expected = readFileSync(join(archived, 'receipt.json'), 'utf8');
const original = readFileSync(join(archived, 'probe.mjs'), 'utf8');
function insertOnce(source, line, suffix) {
  assert.equal(source.split(line).length, 2, 'Pinned insertion point changed');
  return source.replace(line, line + suffix);
}
let probe = insertOnce(original, 'let settled=null, crest=null, earlierEscape=false, release=null;',
  '\n const samples = [[0, ...start]];');
probe = insertOnce(probe, 'const p=ball.translation(),v=ball.linvel();',
  '\n  samples.push([i, start[0]+p.x, start[1]+p.y, start[2]+p.z]);');
probe = probe.replace('return {settled,crest,earlierEscape,release,passes};',
  'return {settled,crest,earlierEscape,release,passes,samples};');
const temp = mkdtempSync(join(tmpdir(), 'umc-cell-audit-'));
let run;
try {
  symlinkSync(join(repo,'node_modules'),join(temp,'node_modules'));
  const file = join(temp,'observe.mjs');
  writeFileSync(file,probe);
  const result = spawnSync(process.execPath,[file,repo],{encoding:'utf8',maxBuffer:2**22});
  assert.equal(result.status,0,result.stderr);
  run = JSON.parse(result.stdout);
} finally {
  rmSync(temp,{recursive:true,force:true});
}
const dt = 1/960;
const cell = p => p.map(x => Math.floor(x/.060));
function report(samples, lastTick) {
  assert.equal(samples.length,4201);
  const changes = [{tick:0,cell:cell(samples[0].slice(1))}];
  let maxStep = 0, multipleFaces = 0;
  let previous = samples[0].slice(1), previousCell = cell(previous);
  for (let i=1; i<=lastTick; i++) {
    const [tick,...point] = samples[i];
    assert.equal(tick,i);
    assert(point.every(Number.isFinite));
    const here = cell(point);
    const faces = here.reduce((n,v,axis)=>n+Math.abs(v-previousCell[axis]),0);
    maxStep = Math.max(maxStep,Math.hypot(...point.map((v,a)=>v-previous[a])));
    if (faces) changes.push({tick,cell:here});
    if (faces>1) multipleFaces++;
    previous = point;
    previousCell = here;
  }
  return {lastTick, maxSampleStepMm:maxStep*1000, multiFaceSamplePairs:multipleFaces, changes};
}
const actualSamples = run.actual.samples;
const negativeSamples = run.negative.samples;
delete run.actual.samples;
delete run.negative.samples;
assert.equal(JSON.stringify(run,null,2)+'\n',expected);
assert(run.actual.passes && !run.negative.passes && run.negative.release===null);
const last = Math.round(run.actual.release.t/dt);
assert(Math.abs(last*dt-run.actual.release.t)<1e-12);
console.log(JSON.stringify({cellMm:60,sampleHz:960,archivedReceiptUnchanged:true,
 powered:report(actualSamples,last),disabled:report(negativeSamples,4200)},null,2));
