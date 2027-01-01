import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {gunzipSync} from 'node:zlib';
import {buildRF,rfCore} from '../rf-physics/board.mjs';
import {compareTrace} from '../connected/comparison.mjs';
import {checkInventory} from '../connected/contract.mjs';
const rows=gunzipSync(readFileSync(new URL('./evidence/physics.jsonl.gz',import.meta.url))).toString().trim().split('\n').map(JSON.parse);
let rig;const results=[];let current;
try{
 for(const {params,inlet,row} of rows){
  if(inlet==='helper'){
   rig?.dispose();const {word,requests,...opts}=params;
   rig=await buildRF(word,opts);checkInventory(rig);
   current={word,requests,rows:[]};results.push(current);
   assert.equal(row.old,word);
  }
  const verdict=compareTrace(row.old,row,rig.component,{core:rfCore,inlets:['READ','FLIP']});
  assert.equal(verdict.ok,row.status!=='fail',JSON.stringify(verdict));
  const prev=current.rows.at(-1);
  if(prev){assert.equal(prev.word,row.old);assert.equal(prev.tick,row.tick-row.elapsed);}
  current.rows.push({inlet,status:row.status,old:row.old,word:row.word,tick:row.tick,exit:row.exit,last:row.events.at(-1)?.port,cause:row.cause,errors:row.errors??[]});
 }
}finally{rig?.dispose()}
assert.equal(results.length,4);
const flat=results.flatMap(x=>x.rows);
assert.equal(flat.filter(x=>x.status==='pass').length,5);
assert.equal(flat.filter(x=>x.status==='fail').length,2);
assert.equal(flat.filter(x=>x.status==='waiting').length,4);
const marginRows=gunzipSync(readFileSync(new URL('./evidence/margin.jsonl.gz',import.meta.url))).toString().trim().split('\n').map(JSON.parse);
const {word,requests,...opts}=marginRows[0].params;
rig=await buildRF(word,opts);
try{for(const {row} of marginRows)assert.equal(compareTrace(row.old,row,rig.component,{core:rfCore,inlets:['READ','FLIP']}).ok,row.status!=='fail');
assert.equal(marginRows[1].row.status,'fail');}finally{rig.dispose();}
console.log(JSON.stringify({results,requested:9,completed:5,failed:2,unattempted:2,increasedReserve:marginRows.map(({inlet,row})=>({inlet,status:row.status,old:row.old,word:row.word,exit:row.exit,cause:row.cause}))},null,2));
