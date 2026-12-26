import assert from 'node:assert/strict';
import {readFileSync,writeFileSync} from 'node:fs';
import {pathToFileURL} from 'node:url';
import {join,resolve} from 'node:path';
const lab=resolve(process.argv[2]), reg=JSON.parse(readFileSync(process.argv[3],'utf8')), target=resolve(process.argv[4]);
const {Builder,crossSL}=await import(pathToFileURL(join(lab,'sl-network.mjs')));
const g=new Builder(), regs=[], exits=Array.from({length:11},(_,j)=>-2-j);
for(let k=0;k<2;k++){
 const start=g.bits.length, output=[[],[],[],[]];
 for(let j=0;j<16;j++)g.part((k?'B':'A')+'.'+j,reg.ready0[j]);
 for(let j=0;j<16;j++)for(let p=0;p<3;p++){
  const d=reg.routes[j][p];
  if(d<32)g.connect([start+j,p],2*start+d);else output[d-32].push([start+j,p]);
 }
 regs.push({start,entries:reg.entries.map(i=>2*start+i),output});
}
const linkOutput=(src,d)=>{for(const o of src)g.connect(o,d);};
function callerBank(name,callee,returnPorts,callers){
 const m=returnPorts.map((_,v)=>Array.from({length:callers},(_,j)=>{
  const [scan,base]=g.pair(name+'.bank'+v+'.caller'+j,0);
  let channels=[base],n=returnPorts.length===1?2:3;
  while(channels.length<n)channels.push(...g.duplicate(name+'.marker',channels.shift()));
  return {scan,set:channels[0],restore:channels[1],clear:channels[2]};
 }));
 const entries=m[0].map(x=>x.set.input);
 for(let j=0;j<callers;j++){
  for(let v=0;v<m.length;v++)g.link(m[v][j].set,v+1<m.length?m[v+1][j].set.input:callee);
 }
 returnPorts.forEach((src,v)=>{
  linkOutput(src,m[v][0].scan.input);
  for(let j=0;j<callers;j++){
   const t=m[v][j];
   g.connect(t.scan.outputs[0],t.restore.input);
   g.link(t.restore,j+1<callers?m[v][j+1].scan.input:exits[10]);
   if(m.length===2)g.connect(t.scan.outputs[1],m[1-v][j].clear.input);
  }
 });
 function finish(v,j,d){
  if(m.length===2)g.link(m[1-v][j].clear,d);
  else g.connect(m[v][j].scan.outputs[1],d);
 }
 return {entries,finish};
}
const [A,B]=regs;
const ar=callerBank('AR',A.entries[0],A.output.slice(0,2),3);
const br=callerBank('BR',B.entries[0],B.output.slice(0,2),2);
const bw0=callerBank('BW0',B.entries[1],[B.output[2]],2);
const bw1=callerBank('BW1',B.entries[2],[B.output[3]],2);
// Physical return rails only; these choices are hardwired at construction.
ar.finish(0,0,exits[0]); ar.finish(1,0,exits[1]);
ar.finish(0,1,exits[8]); ar.finish(1,1,br.entries[1]);
ar.finish(0,2,br.entries[1]); ar.finish(1,2,exits[9]);
linkOutput(A.output[2],exits[2]);linkOutput(A.output[3],exits[3]);
br.finish(0,0,exits[4]);br.finish(1,0,exits[5]);
br.finish(0,1,bw1.entries[1]);br.finish(1,1,bw0.entries[1]);
bw0.finish(0,0,exits[6]);bw0.finish(0,1,exits[9]);
bw1.finish(0,0,exits[7]);bw1.finish(0,1,exits[8]);
const entries=[ar.entries[0],A.entries[1],A.entries[2],br.entries[0],bw0.entries[0],bw1.entries[0],ar.entries[1],ar.entries[2]];
assert.ok(g.wires.every(ws=>ws.every(v=>v!==-1)));
const n=g.bits.length,wire=Int32Array.from(g.wires.flat()), markerReady=g.bits.slice(32);
function ready(a,b){return Uint8Array.from([...(a?reg.ready1:reg.ready0),...(b?reg.ready1:reg.ready0),...markerReady]);}
function spec(a,b,op){
 if(op===0)return [a,b,a]; if(op===1)return [0,b,2]; if(op===2)return [1,b,3];
 if(op===3)return [a,b,4+b]; if(op===4)return [a,0,6]; if(op===5)return [a,1,7];
 let v=a+b+op-6; return [a,v%2,8+Math.floor(v/2)];
}
const tests=[];
for(let a=0;a<2;a++)for(let b=0;b<2;b++)for(let op=0;op<8;op++){
 const bits=ready(a,b);let cursor=entries[op],S=0,L=0,visits=0;
 while(cursor>=0){assert.ok(++visits<=1000);let e=crossSL(wire,bits,cursor);cursor=e.next;e.entrance==='L'?L++:S++;}
 const [na,nb,exit]=spec(a,b,op);assert.deepEqual(bits,ready(na,nb));assert.equal(cursor,exits[exit]);
 tests.push({a,b,op,S,L,visits,charged:2*S+12*L,exit});
}
const code=d=>d>=0?d:2*n+(-2-d);
const routes=g.wires.map(ws=>ws.map(code));
const continuation=regs.map(r=>r.output.map(src=>{
 const x=src.map(([s,o])=>routes[s][o]);assert.equal(new Set(x).size,1);return x[0];}));
const artifact={sites:n,routes,entries,markerReady,continuation,tests};
writeFileSync(target,JSON.stringify(artifact,null,2)+'\n');
console.log(JSON.stringify({sites:n,entries,continuation,tests},null,2));
