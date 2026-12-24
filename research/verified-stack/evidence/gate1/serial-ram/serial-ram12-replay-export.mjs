import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {pathToFileURL} from 'node:url';
import {resolve} from 'node:path';
const {crossSL}=await import(pathToFileURL(resolve(process.argv[2])));
const routes=[[1,9,2],[7,7,0],[15,5,6],[11,1,4],[33,9,10],[32,1,8],[21,13,14],[25,5,12],[17,5,18],[23,23,16],[35,21,22],[34,17,20],[13,29,26],[31,31,24],[35,29,30],[34,25,28]];
const call=(r,op)=>32*r+[3,19,27][op];
const memory=(a,i)=>6+2*a+i,extReg=i=>10+i,writeValue=v=>v===0?1:2,term=o=>-2-o;
const continuation=(r,o)=>r<6?(o<2?(r<2?call(memory(o,r),0):call(memory(o,Math.floor((r-2)/2)),writeValue((r-2)%2))):(r<5?call(r+1,writeValue(o-2)):term(o))):r<10?(o<2?call(extReg((r-6)%2),writeValue(o)):((r-6)%2===0?call(extReg(1),0):term(1))):(o<2?call(2+2*(r-10)+o,0):(r===10?call(1,0):term(0)));
const wire=Int32Array.from(Array.from({length:12},(_,r)=>routes.map(row=>row.map(p=>p<32?32*r+p:continuation(r,p-32)))).flat(2));
assert.equal(wire.length,576);
const exported=JSON.parse(readFileSync(process.argv[3],'utf8'));
assert.equal(exported.sites,192);assert.equal(exported.exitCount,4);
assert.deepEqual(exported.wire,Array.from(wire));
assert.deepEqual(exported.entries,[call(0,0),call(10,0),call(0,1),call(0,2)]);
console.log('PASS exact Lean typed flatten: all 576 destinations and 4 declared entries');
const cell=b=>[b,b,1,1,1,1,1,1,b,b,1,1,b,b,1,1];
const word=x=>[x%2,x>>1];
const init=(a,x,y,d)=>Uint8Array.from([...Array(6).fill(a),...word(x),...word(y),...word(d)].flatMap(cell));
function run(entry,bits){
 let n=0,contacts=0,cut=[];
 while(entry>=0&&n<200){
  const e=crossSL(wire,bits,entry);entry=e.next;n++;contacts+=e.entrance==='L'?12:2;
  if(entry>=0){let src=Math.floor(e.site/16),target=Math.floor(entry/32),p=entry%32;if(src!==target&&target>=6&&(p===19||p===27))cut.push([target,p===19?0:1]);}
 }
 return {exit:entry,n,contacts,cut,bits};
}
function hamming(x,y){return (x%2===y%2?0:1)+(Math.floor(x/2)===Math.floor(y/2)?0:1);}
let n=0;const hist={};
for(let a=0;a<2;a++)for(let x=0;x<4;x++)for(let y=0;y<4;y++)for(let d=0;d<4;d++){
 const s=a?y:x,budget=64+10*hamming(s,d);
 const cases=[['load',call(0,0),0,init(a,x,y,s),budget,[[10,s%2],[11,s>>1]]],
 ['store',call(10,0),1,init(a,a?x:d,a?d:y,d),budget,[[memory(a,0),d%2],[memory(a,1),d>>1]]],
 ...[0,1].map(v=>['set'+v,call(0,writeValue(v)),2+v,init(v,x,y,d),a===v?48:108,[]])];
 for(const [op,entry,exit,expected,visits,cut] of cases){
  const e=run(entry,init(a,x,y,d));assert.equal(e.exit,term(exit));assert.deepEqual(e.bits,expected);
  assert.equal(e.n,visits);assert.equal(e.contacts,7*visits);assert.deepEqual(e.cut,cut);
  (hist[op]??=new Set()).add(e.n);n++;
 }
}
console.log(JSON.stringify({cases:n,sites:192,wires:576,counts:Object.fromEntries(Object.entries(hist).map(([k,s])=>[k,[...s]]))}));
