// Reproduce and independently execute the exact bounded TreeRAM circuit.
// Usage: node tree-ram12-replay.mjs /path/to/research/vtech/lab/sl-network.mjs
import assert from 'node:assert/strict';
import {pathToFileURL} from 'node:url';
import {resolve} from 'node:path';
const {Builder,crossSL}=await import(pathToFileURL(resolve(process.argv[2])));
const g=new Builder(),readers=Array.from({length:9},(_,i)=>g.reader('RAM.reader'+i,1));
const R=r=>readers[r].read.input,W=r=>readers[r].write.input,T=p=>-2-p;
const link=(r,z,o,w)=>{
 for(const [bit,next] of [[0,z],[1,o]]){
  g.connect(readers[r].read.outputs[bit],readers[r].restore[bit].input);
  g.link(readers[r].restore[bit],next);
 }
 g.link(readers[r].write,w);
};
link(0,R(3),R(6),W(1));link(1,W(3),W(6),W(2));link(2,W(4),W(7),T(4));
for(const base of [3,6]){
 link(base,R(base+1),R(base+2),T(4));
 link(base+1,T(0),T(2),W(base+2));link(base+2,T(1),T(3),T(4));
}
// Independent literal representation from the Lean six-row reader table.
const rr=r=>2*(6*r+1)+1,ww=r=>2*(6*r+4)+1;
const room=(r,j,p)=>2*(6*r+j)+p;
const rows=(r,z,o,w)=>[[room(r,2,1),room(r,0,1),room(r,1,0)],
 [room(r,3,1),room(r,3,1),room(r,0,0)],[z,room(r,2,1),room(r,3,0)],
 [room(r,5,1),room(r,0,1),room(r,2,0)],[w,room(r,4,1),room(r,5,0)],
 [o,room(r,0,1),room(r,4,0)]];
const leaf=r=>[...rows(r,rr(r+1),rr(r+2),T(4)),...rows(r+1,T(0),T(2),ww(r+2)),...rows(r+2,T(1),T(3),T(4))];
const graph=[...rows(0,rr(3),rr(6),ww(1)),...rows(1,ww(3),ww(6),ww(2)),
 ...rows(2,ww(4),ww(7),T(4)),...leaf(3),...leaf(6)];
assert.deepEqual(g.wires,graph);
const wire=Int32Array.from(g.wires.flat());
const rb=b=>[b,b,1,1,1,1];
const wb=x=>[...rb(x%2),...rb(x>>1),...rb(x>>1)];
const init=(a,x,y)=>Uint8Array.from([...rb(a),...rb(a),...rb(a),...wb(x),...wb(y)]);
function trace(entry,bits,network=wire){
 let n=0,cost=0;
 while(entry>=0&&n<200){const e=crossSL(network,bits,entry);entry=e.next;n++;cost+=e.entrance==='L'?12:2;}
 return {exit:entry,n,cost,bits};
}
let counts={},cases=0;
for(let a=0;a<2;a++)for(let x=0;x<4;x++)for(let y=0;y<4;y++){
 const value=a?y:x;
 for(const [name,p,exit,exp,n] of [
  ['read',R(0),T(value),init(a,x,y),24+4*(a+value%2+(value>>1))],
  ['low',R(1),T(4),init(a,a?x:x^1,a?y^1:y),18+4*a],
  ['high',R(2),T(4),init(a,a?x:x^2,a?y^2:y),28+4*a],
  ['address',W(0),T(4),init(a^1,x,y),30]]){
  const observed=trace(p,init(a,x,y));assert.equal(observed.exit,exit);
  assert.deepEqual(observed.bits,exp);assert.equal(observed.n,n);assert.equal(observed.cost,7*n);
  (counts[name]??=new Set()).add(observed.n+':'+observed.cost);cases++;
 }
}
assert.equal(cases,128);
const merged=Int32Array.from(wire.map(v=>v<=-2&&v>=-5?-2:v));
assert.equal(trace(R(0),init(0,0,0),merged).exit,T(0));
assert.equal(trace(R(0),init(0,1,0),merged).exit,T(0));
assert.equal(trace(R(0),init(0,1,0),wire).exit,T(1));
console.log(JSON.stringify({cases,sites:g.wires.length,wires:wire.length,counts:Object.fromEntries(Object.entries(counts).map(([k,s])=>[k,[...s]])),mergedCollision:'READ 0 vs READ 1 at address 0: same exterior exit after merge'}));
