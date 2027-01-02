import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {gunzipSync} from 'node:zlib';
const read=(name,gzip=false)=>{
 const buffer=readFileSync(new URL(name,import.meta.url));
 return JSON.parse(gzip?gunzipSync(buffer):buffer);
};
const reports=[['0100','live-full-0100'],['0001','live-up24-0001']].map(([word,old])=>{
 const newReport=read('diagnostic-'+word+'.json.gz',true), baseline=read('../rf-guard-merge-2027-01-02/'+old+'.json');
 assert.deepEqual(newReport.events.map(({spin,...e})=>e),baseline.events.slice(0,newReport.events.length));
 return newReport;
});
const compare=(r,room,tick,expected)=>{
 const at=r.diagnostic.find(e=>e.room===room&&e.tick===tick&&e.age===0);
 assert(at&&at.held&&at.phase.C===1&&at.phase.H===1);
 const after=r.events.find(e=>e.tick>tick&&e.port.startsWith(room+'/')&&/\/(B.out|D.left|D.right)$/.test(e.port));
 assert.equal(after.port,room+'/'+expected);
 const samples=r.diagnostic.filter(e=>e.room===room&&e.tick>=tick&&e.tick<=tick+600);
 const impulses=samples.flatMap(s=>s.contacts.map(c=>({age:s.age,...c})));
 assert.equal(impulses[0].kind,'tray');
 assert.equal(impulses[0].age,55);
 return {room,tick,exit:after.port,firstImpulse:impulses[0].impulse,maxImpulse:Math.max(...impulses.map(x=>x.impulse)),helperContacts:impulses.filter(c=>c.kind==='helper').length};
};
const continuous=[
 compare(reports[0],'B/X',299846,'B.out'),
 compare(reports[0],'A/X',389930,'D.right'),
 compare(reports[1],'A/X',173359,'D.right')
];
assert(continuous[0].helperContacts>0);
assert(continuous.slice(1).every(r=>r.helperContacts===0));
console.log(JSON.stringify({continuous}));
for(const boundary of ['merge2','merge3']){
 const d=read('replay-'+boundary+'.json.gz',true);
 assert.equal(d.boundary,boundary+'.out');assert.equal(d.rows.length,48);
 const keys=new Set(d.rows.map(r=>JSON.stringify([r.sample,r.origin,r.pose,r.spinMode])));
 assert.equal(keys.size,48);assert(d.rows.every(r=>r.held&&r.actualHelper.settled));
 const summary={};
 for(const r of d.rows){
   const key=r.spinMode+'@'+r.origin.join(',');
   summary[key]??={};summary[key][r.outcome]=(summary[key][r.outcome]??0)+1;
 }
 console.log(JSON.stringify({boundary,summary}));
}
