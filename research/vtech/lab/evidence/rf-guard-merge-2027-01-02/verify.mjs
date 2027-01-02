import assert from 'node:assert/strict';
import fs from 'node:fs';
const read=p=>JSON.parse(fs.readFileSync(new URL(p,import.meta.url)));
const screen=read('screen.json');
assert.equal(screen.results.length,81);
assert.equal(screen.results.filter(x=>!x.hits.length).length,54);
assert.equal(screen.feedback.length,24);
assert(screen.feedback.every(x=>!x.hits.length));
const paths=r=>r.events.filter(x=>x.kind==='route').map(x=>x.port);
const seq=(id,n)=>Array.from({length:n},(_,i)=>id+'-'+i+'.out');
const left=['A.R1',...seq('A-merge',2),'M.out'];
const zero=['A.R0',...seq('A-forward',5),'B.R0'];
const right=['A.R0',...seq('A-forward',5),'B.R1',...seq('B-return',14),'B.Done',...seq('B-merge',5),'M.out'];
const parity=s=>String(s[2].word^s[3].word)+String(s[0].word^s[1].word);
const ready=r=>r.resident.length===4&&r.resident.every(Boolean)&&r.after.every(x=>x.settled&&x.phase.C===1&&x.phase.H===1);
for(const [name,ports,before,after] of [['live-0001.json',left,'01','01'],['live-0100.json',right,'10','00'],['live-full-0000.json',zero,'00','00']]){
 const r=read(name);
 assert.deepEqual(paths(r),ports);
 assert(r.exit&&ready(r));
 assert.equal(parity(r.before),before);assert.equal(parity(r.after),after);
 assert.equal(r.stop,ports.at(-1));
 console.log(JSON.stringify({name,before,after,exit:r.stop,readyTick:r.tick}));
}
const previous=read('../rf-guard-forward-2027-01-02/live-feedback-0000.json');
const z=read('live-full-0000.json');
for(const k of ['events','before','after','exit','tick','resident'])assert.deepEqual(z[k],previous[k]);
const fast=read('live-full-0001.json');
assert.deepEqual(paths(fast),[...left,'M-return-0.out']);
assert.equal(fast.stop,'escaped');assert.equal(fast.exit,null);
const slow=read('live-full-0100.json');
assert.deepEqual(paths(slow),[...right,...seq('M-return',17)]);
assert.equal(slow.stop,'time limit');assert.equal(slow.exit,null);
const rise=read('live-up24-0001.json');
assert.deepEqual(paths(rise),[...left,...seq('M-return',16),...left,...seq('M-return',16)]);
assert.equal(rise.stop,'time limit');assert.equal(rise.exit,null);
for(const r of [slow,rise]){
 const i=r.events.findIndex(x=>x.port==='M-return-'+(r===slow?16:15)+'.out');
 const events=r.events.slice(i+1);
 const j=events.findIndex(x=>x.port==='A/X/D.right');
 assert(j>=0);assert(!events.slice(0,j).some(x=>x.port==='A/X/B.out'));
 assert(!paths(r).includes('A.Done'));
}
console.log('Complete nonzero histories failed, as recorded; both approach routes and final FLIP boundary crossings observed.');
