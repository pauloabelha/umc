// Comparison experiment only: the old common-output 208-site block,
// honest 220-site outer caller-marker wrap, and chosen direct 216-site
// distinct-continuation design. No global minimality inference.
import {buildDistinctLogic,executeDistinctLogic,OPS} from './register-logic-distinct.mjs';
import {buildLogicWrap,executeWrap} from './register-logic-wrap-alternative.mjs';
import {buildRegLogic,executeRegLogic} from './register-logic-alu.mjs';
import {readFileSync} from 'node:fs';import assert from 'node:assert/strict';
const reg=JSON.parse(readFileSync(process.argv[2]??new URL('./register-cell.json',import.meta.url),'utf8'));
const base=buildRegLogic(reg),wrapped=buildLogicWrap(reg),distinct=buildDistinctLogic(reg);
for(const [i,op] of OPS.entries()){
 const counts=[[],[],[]];
 for(let a=0;a<2;a++)for(let b=0;b<2;b++){
  const old=executeRegLogic(base,base.ready(a,b),i),w=executeWrap(wrapped,wrapped.ready(a,b),i),d=executeDistinctLogic(distinct,distinct.ready(a,b),i);
  assert.equal(w.S,w.L);assert.equal(d.S,d.L);assert.equal(w.exit,d.exit);
  assert.deepEqual(w.bits,wrapped.ready(old.bits[0],old.bits[16]));
  assert.deepEqual(d.bits,distinct.ready(old.bits[0],old.bits[16]));
  counts[0].push(old.S);counts[1].push(w.S);counts[2].push(d.S);
 }
 console.log(op,counts.map(v=>v.join(',')).join(' | '));
}
console.log('sites base/wrapper/distinct',base.sites,wrapped.sites,distinct.sites,'all whole ready states equal');
