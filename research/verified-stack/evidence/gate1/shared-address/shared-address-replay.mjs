// Usage: node shared-address-replay.mjs /path/to/sl-network.mjs shared-address-export.json
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {pathToFileURL} from 'node:url';
import {resolve} from 'node:path';
const {Builder,crossSL}=await import(pathToFileURL(resolve(process.argv[2])));
const exported=JSON.parse(readFileSync(process.argv[3],'utf8'));
const routes=[[1,9,2],[7,7,0],[15,5,6],[11,1,4],[33,9,10],[32,1,8],[21,13,14],[25,5,12],[17,5,18],[23,23,16],[35,21,22],[34,17,20],[13,29,26],[31,31,24],[35,29,30],[34,25,28]], T=o=>-2-o;
for(const m of [1,2,4,8]){
 const g=new Builder(),banks=[0,1].map(v=>Array.from({length:m},(_,i)=>g.reader('M'+v+'.'+i,1)));
 const base=g.bits.length,cellRoutes=routes.map(row=>row.map(p=>p<32?base*2+p:p===32?banks[0][0].read.input:p===33?banks[1][0].read.input:T(2*m+p-34)));
 for(let v=0;v<2;v++)for(let i=0;i<m;i++){
  const r=banks[v][i],set=r.restore[0],restore=r.restore[1],clear=r.write;
  g.connect(r.read.outputs[0],restore.input);g.connect(r.read.outputs[1],banks[1-v][i].write.input);
  g.link(set,v===0?banks[1][i].restore[0].input:2*base+3);
  g.link(restore,i+1<m?banks[v][i+1].read.input:T(2*m+2));
  g.link(clear,T(2*i+(1-v)));
 }
 const wire=Int32Array.from([...g.wires,...cellRoutes].flat());
 const initial=b=>Uint8Array.from([...g.bits,b,b,1,1,1,1,1,1,b,b,1,1,b,b,1,1]);
 const readEntry=i=>banks[0][i].restore[0].input,writeEntry=v=>2*base+(v?27:19);
 if(m===4){assert.equal(exported.sites,64);assert.equal(exported.exitCount,11);
  assert.deepEqual(exported.wire,Array.from(wire));
  assert.deepEqual(exported.entries,[0,1,2,3].map(readEntry).concat([0,1].map(writeEntry)));
  assert.deepEqual(exported.initial0,Array.from(initial(0)));assert.deepEqual(exported.initial1,Array.from(initial(1)));
  console.log('PASS exact Lean typed flattened 192 wires, 6 entries and 2 initialized states');}
 const trace=(p,bt,w=wire)=>{let n=0,C=0;while(p>=0&&n<10000){const e=crossSL(w,bt,p);p=e.next;n++;C+=e.entrance==='L'?12:2;}return {p,n,C,bt};};
 let calls=[],tests=0;
 for(let b=0;b<2;b++)for(let i=0;i<m;i++){const out=trace(readEntry(i),initial(b));
  assert.equal(out.p,T(2*i+b));assert.deepEqual(out.bt,initial(b));assert.equal(out.n,36+12*i);assert.equal(out.C,7*out.n);calls.push(out.n);tests++;}
 for(let b=0;b<2;b++)for(let v=0;v<2;v++){const out=trace(writeEntry(v),initial(b));
  assert.equal(out.p,T(2*m+v));assert.deepEqual(out.bt,initial(v));assert.equal(out.n,b===v?8:18);assert.equal(out.C,7*out.n);tests++;}
 // Real subsequent read and update from previously reached state.
 let b=0,bits=initial(b);
 for(let i=0;i<m;i++){
  const v=1-b;let out=trace(writeEntry(v),bits);assert.equal(out.p,T(2*m+v));b=v;
  out=trace(readEntry(i),bits);assert.equal(out.p,T(2*i+b));assert.deepEqual(bits,initial(b));tests+=2;
 }
 if(m===4){const corrupt=wire.slice();corrupt[(6*2+2)*3]=2*base+3;
  const out=trace(readEntry(2),initial(1),corrupt);assert.equal(out.p,T(2*m+2));
  console.log('PASS missing twin actual fault exit');}
 console.log(JSON.stringify({m,sites:wire.length/3,tests,readCalls:[Math.min(...calls),Math.max(...calls)],updateCalls:[8,18]}));
}
