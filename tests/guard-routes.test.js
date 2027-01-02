import test from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import {feedbackRoute,forwardRoute} from '../research/vtech/lab/booklet/returns/guard-routes.mjs';
import {candidate as archivedFeedback} from '../research/vtech/lab/evidence/rf-guard-return-2027-01-02/candidate.mjs';
const read=path=>JSON.parse(fs.readFileSync(new URL('../research/vtech/lab/evidence/'+path,import.meta.url)));
test('lifted Guard route promoted without changing the archived physical candidate',()=>{
 const r=read('rf-guard-return-2027-01-02/receipt.json');
 const settings={lead:1.2,west:.3,relief:r.sourceOverhang+.00001};
 const a=archivedFeedback(r.source,r.target,settings);
 const b=feedbackRoute(r.source,r.target,settings);
 assert.equal(a.count,b.count);assert.equal(a.drop,b.drop);
 assert.deepEqual(a.c.connections,b.c.connections);
 assert.deepEqual(a.c.bodies(),b.c.bodies());
 const other=feedbackRoute(r.source,r.target,{...settings,id:'arbitrary'}).c;
 assert.equal(other.instances.length,b.c.instances.length);
 assert(other.instances.every(i=>i.id.startsWith('arbitrary-')));
});
test('downhill Guard route uses actual frames, independent occurrence IDs and no lifts',()=>{
 const r=read('rf-guard-forward-2027-01-02/screen.json');
 const c=forwardRoute(r.source,r.target,{...r.results.find(x=>!x.hits.length).parameters,id:'edge'});
 assert.equal(c.instances.length,5);
 assert.equal(c.connections.length,4);
 assert(c.instances.every(i=>i.id.startsWith('edge-')));
 assert(c.bodies().every(b=>!b.drive));
});

test('both Guard merge approaches and lifted return use real, matching boundary frames',async()=>{
 const {mergeApproaches}=await import('../research/vtech/lab/booklet/returns/guard-routes.mjs');
 const {validateFrames}=await import('../src/socket.js');
 const r=read('rf-guard-merge-2027-01-02/screen.json');
 const {a,b}=r.frames;
 const {m,ar,br}=mergeApproaches(a.R1,b.Done,{...r.params,relief:r.sourceRelief});
 const lifted=feedbackRoute(m.port('M','out'),a.FLIP,{count:9,lead:.6,west:.6,id:'M-return'});
 function endpoints(c,s,t){
   validateFrames(s,c.port(c.instances[0].id,'in'));
   validateFrames(c.port(c.instances.at(-1).id,'out'),t);
 }
 endpoints(ar,a.R1,m.port('M','left'));
 endpoints(br,b.Done,m.port('M','right'));
 endpoints(lifted.c,m.port('M','out'),a.FLIP);
 assert.equal(ar.instances.length,2);assert.equal(br.instances.length,5);
 assert.equal(lifted.c.instances.length,17);
 assert.equal(lifted.count,9);
 assert(lifted.drop>0);
 assert(!r.feedback.find(x=>x.count===9&&x.lead===.6&&x.west===.6).hits.length);
 const braked=feedbackRoute(m.port('M','out'),a.FLIP,{count:8,lead:.6,west:.6,firstRise:.24,id:'M-return'});
 endpoints(braked.c,m.port('M','out'),a.FLIP);
 assert.equal(braked.c.instances.length,16);
 assert.equal(braked.c.instances[0].component.ports.out.position[1],.24);
 assert(braked.c.bodies().filter(body=>body.owner==='M-return-0').every(body=>!body.drive));
});
