// Reproduce actual flattened Lean circuits with a second static generator.
// Usage: node serial-general-replay.mjs path/to/sl-network.mjs serial-general-export.json
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {pathToFileURL} from 'node:url';
import {resolve} from 'node:path';
const {crossSL}=await import(pathToFileURL(resolve(process.argv[2])));
const sample=JSON.parse(readFileSync(process.argv[3],'utf8'));
const local=[[1,9,2],[7,7,0],[15,5,6],[11,1,4],[33,9,10],[32,1,8],[21,13,14],[25,5,12],[17,5,18],[23,23,16],[35,21,22],[34,17,20],[13,29,26],[31,31,24],[35,29,30],[34,25,28]];
const R=0,W0=1,W1=2,call=(r,op)=>32*r+[3,19,27][op],writeValue=v=>v===0?W0:W1,term=o=>-2-o;
const cell=b=>[b,b,1,1,1,1,1,1,b,b,1,1,b,b,1,1];
const bitAt=(a,i)=>Math.floor(a/2**i)%2;
let all=0;
for(const data of sample){
 const {k,w}=data,words=2**k,nodes=words-1,contexts=3*w,A=contexts*nodes,M=words*w,N=A+M+w;
 const mem=(a,i)=>A+w*a+i,ext=i=>A+M+i,node=(ctx,h)=>ctx*nodes+h,depth=h=>Math.floor(Math.log2(h+1)),first=d=>2**d-1;
 const target=(ctx,a)=>ctx<w?call(mem(a,ctx),R):call(mem(a,Math.floor((ctx-w)/2)),writeValue((ctx-w)%2));
 const decoder=ctx=>nodes===0?target(ctx,0):call(node(ctx,0),R);
 const addrWrite=(ctx,h,v)=>h+1<first(depth(h)+1)?call(node(ctx,h+1),writeValue(v)):ctx+1<contexts?call(node(ctx+1,first(depth(h))),writeValue(v)):term(2+2*depth(h)+v);
 const continuation=(r,o)=>{
  if(r<A){const ctx=Math.floor(r/nodes),h=r%nodes;
   if(o<2){let c=2*h+1+o;return c<nodes?call(node(ctx,c),R):target(ctx,c-nodes);}
   return addrWrite(ctx,h,o-2);
  }
  if(r<A+M){const i=(r-A)%w;return o<2?call(ext(i),writeValue(o)):i+1<w?call(ext(i+1),R):term(1);}
  const i=r-(A+M);
  return o<2?decoder(w+2*i+o):i+1<w?decoder(i+1):term(0);
 };
 const wire=Int32Array.from(Array.from({length:N},(_,r)=>local.map(row=>row.map(p=>p<32?32*r+p:continuation(r,p-32)))).flat(2));
 assert.equal(data.sites,16*N);assert.equal(data.exitCount,2+2*k);assert.deepEqual(data.wire,Array.from(wire));
 const load=decoder(0),store=call(ext(0),R),set=(i,v)=>call(node(0,first(i)),writeValue(v));
 assert.deepEqual(data.entries,[load,store,...Array.from({length:k},(_,i)=>[set(i,0),set(i,1)]).flat()]);
 const logical=(a,memWords,extWord)=>[...Array.from({length:A},(_,r)=>bitAt(a,k-1-depth(r%nodes))),
  ...memWords.flatMap(v=>Array.from({length:w},(_,i)=>bitAt(v,i))),...Array.from({length:w},(_,i)=>bitAt(extWord,i))];
 const initial=(a,memWords,d)=>Uint8Array.from(logical(a,memWords,d).flatMap(cell));
 assert.deepEqual(data.initial,Array.from(initial(data.address,data.memory,data.register)));
 const run=(p,bits)=>{let count=0,contacts=0;while(p>=0&&count<100000){const e=crossSL(wire,bits,p);p=e.next;count++;contacts+=e.entrance==='L'?12:2;}assert.ok(p<0);return {p,count,contacts};};
 const hamming=(a,b)=>Array.from({length:w},(_,i)=>bitAt(a,i)!==bitAt(b,i)?1:0).reduce((a,b)=>a+b,0);
 let tests=0;
 for(let a=0;a<words;a++)for(let n=0;n<16;n++){
  const memWords=Array.from({length:words},(_,r)=>(n+3*r+a)%2**w),d=(n*3+rng(n+a))%2**w;
  const expectedCalls=w*(12*k+20)+10*hamming(memWords[a],d);
  let bits=initial(a,memWords,d),t=run(load,bits);assert.equal(t.p,term(0));assert.equal(t.count,expectedCalls);assert.equal(t.contacts,7*t.count);assert.deepEqual(bits,initial(a,memWords,memWords[a]));tests++;
  bits=initial(a,memWords,d);t=run(store,bits);const mw=memWords.slice();mw[a]=d;assert.equal(t.p,term(1));assert.equal(t.count,expectedCalls);assert.equal(t.contacts,7*t.count);assert.deepEqual(bits,initial(a,mw,d));tests++;
  // Same actual state, no resetting helpers or register flags between SET operations.
  bits=initial(a,memWords,d);let addr=a;
  for(let i=0;i<k;i++)for(const v of [0,1]){
   const ix=k-1-i,old=bitAt(addr,ix);t=run(set(i,v),bits);
   addr=addr+(v-old)*2**ix;
   assert.equal(t.p,term(2+2*i+v));assert.equal(t.count,contexts*2**i*(old===v?8:18));assert.equal(t.contacts,7*t.count);
   assert.deepEqual(bits,initial(addr,memWords,d));tests++;
  }
  t=run(load,bits);assert.equal(t.p,term(0));assert.deepEqual(bits,initial(addr,memWords,memWords[addr]));tests++;
 }
 all+=tests;
 console.log(JSON.stringify({k,w,sites:16*N,wires:wire.length,decoderCells:A,tests}));
}
console.log('PASS exact Lean/runtime wire+entry+state export correspondence; '+all+' operation executions');
function rng(n){return ((n*1103515245+12345)>>>16)&255;}
