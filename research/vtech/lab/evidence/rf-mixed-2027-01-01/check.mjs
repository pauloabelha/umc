import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {gunzipSync} from 'node:zlib';
import {resolve} from 'node:path';
import {pathToFileURL} from 'node:url';
const root=resolve(process.argv[2]??'.');
const fromRoot=async name=>import(pathToFileURL(resolve(root,'research/vtech/lab/booklet',name)).href);
const {buildRF,rfCore}=await fromRoot('rf-physics/board.mjs');
const {compareTrace}=await fromRoot('connected/comparison.mjs');
const {checkInventory}=await fromRoot('connected/contract.mjs');
const rows=gunzipSync(readFileSync(new URL('receipts.jsonl.gz',import.meta.url))).toString().trim().split('\n').map(JSON.parse);
const worlds=[];
let rig;
try{
 for(const {params,inlet,row} of rows){
  if(inlet==='helper'){
   rig?.dispose();
   const {word,requests,...options}=params;
   rig=await buildRF(word,options);checkInventory(rig);
   worlds.push({word,requests,events:[],setup:row.status});
   assert.equal(row.old,word);
  }
  const w=worlds.at(-1),prev=w.events.at(-1);
  const c=compareTrace(row.old,row,rig.component,{core:rfCore,inlets:['READ','FLIP']});
  assert.equal(c.ok,row.status!=='fail',JSON.stringify(c));
  if(inlet==='helper'){w.initialTick=row.tick;continue;}
  assert.equal(inlet,w.requests[w.events.length]);
  assert.equal(row.old,prev?.word??w.word);
  assert.equal(row.tick-row.elapsed,prev?.tick??w.initialTick);
  const controls=row.balls.filter(b=>b.material==='C');
  assert.equal(controls.length,1);
  assert.equal(controls[0].id,'control@'+(w.events.length+1));
  w.events.push({inlet,old:row.old,word:row.word,exit:row.exit,status:row.status,tick:row.tick,elapsed:row.elapsed,contacts:row.events.length,cause:row.cause,errors:row.errors??[]});
 }
}finally{rig?.dispose();}
const [a,b]=worlds;
assert.deepEqual(a.requests,['READ','FLIP','READ']);
assert.deepEqual(b.requests,['FLIP','READ','READ']);
const counts=w=>Object.fromEntries(['R0','R1','Done'].map(x=>[x,w.events.filter(e=>e.exit===x).length]));
const witness=a.events.length===3&&b.events.length===3&&[...a.events,...b.events].every(e=>e.status==='pass')&&a.events.at(-1).word===b.events.at(-1).word&&JSON.stringify(counts(a))!==JSON.stringify(counts(b));
assert(witness,"order witness not retained");
assert.equal(worlds.length,3);
assert.equal(worlds.flatMap(w=>w.events).filter(e=>e.status==="pass").length,10);
console.log(JSON.stringify({worlds,completed:worlds.flatMap(w=>w.events).filter(e=>e.status==='pass').length,failed:worlds.flatMap(w=>w.events).filter(e=>e.status==='fail').length,requested:worlds.reduce((n,w)=>n+w.requests.length,0),nonabelian:{witness,a:counts(a),b:counts(b)}},null,2));
