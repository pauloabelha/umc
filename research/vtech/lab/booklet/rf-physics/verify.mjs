import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {gunzipSync} from 'node:zlib';
import {buildRF,rfCore} from './board.mjs';
import {compareTrace} from '../connected/comparison.mjs';
import {checkInventory} from '../connected/contract.mjs';
const parse=name=>gunzipSync(readFileSync(new URL('./evidence/'+name,import.meta.url))).toString().trim().split('\n').map(JSON.parse);
const key=(w,op)=>w+':'+op,covered=new Set(),summaries=[];
for(const name of ['nominal.jsonl.gz','rejected-high-deck.jsonl.gz']){
  let passed=0,failed=0,preload=0;
  let rig=null,params=null;
  try{
    for(const {params:p,inlet,row} of parse(name)){
      if(inlet==='helper'){
        rig?.dispose();params=p;const {word,requests,...options}=params;rig=await buildRF(word,options);
        checkInventory(rig);preload++;
      }
      const result=compareTrace(row.old,row,rig.component,{core:rfCore,inlets:['READ','FLIP']});
      if(row.status==='fail'){assert(!result.ok);failed++;continue;}
      assert(result.ok,JSON.stringify(result.errors));
      if(inlet!=='helper'){passed++;if(name==='nominal.jsonl.gz')covered.add(key(row.old,inlet));}
    }
  }finally{rig?.dispose()}
  summaries.push({name,preload,passed,failed});
}
assert.equal(covered.size,8);
assert.deepEqual(summaries,[{name:'nominal.jsonl.gz',preload:6,passed:9,failed:0},{name:'rejected-high-deck.jsonl.gz',preload:2,passed:1,failed:2}]);
console.log(JSON.stringify({summaries,covered:[...covered].sort()},null,2));
