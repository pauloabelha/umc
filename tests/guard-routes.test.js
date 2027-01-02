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
