// Superset of the shared RegCell arithmetic prototype. Build a single
// physical A/B bank, then lower a fixed truth table to caller-return wires.
// The table is a construction-time description, not a runtime interpreter.
import {Builder,crossSL} from './sl-network.mjs';
export const OPS=Object.freeze(['AR','AW0','AW1','BR','BW0','BW1','ADD0','ADD1','AND','OR','XOR','SUB0','SUB1','CMP0','CMP1','EQ0','EQ1','SHL0','SHL1','SHR0','SHR1']);
export const OUT=Object.freeze({AR0:0,AR1:1,AW0:2,AW1:3,BR0:4,BR1:5,BW0:6,BW1:7,ADD0:8,ADD1:9,AND:10,OR:11,XOR:12,SUB0:13,SUB1:14,CMP0:15,CMP1:16,EQ0:17,EQ1:18,SHL0:19,SHL1:20,SHR0:21,SHR1:22,FAULT:23});
const exit=x=>-2-x;
const E=op=>({exit:op}),W=(value,ret)=>({write:value,exit:ret}),R=contexts=>({read:contexts});
const same=(a,b)=>JSON.stringify(a)===JSON.stringify(b);
function truth(op,a,b){
 switch(op){
  case 'ADD0':case 'ADD1':{
   const c=Number(op.endsWith('1')),n=a+b+c;
   return {newB:n%2,exit:OUT.ADD0+Math.floor(n/2)};
  }
  case 'SUB0':case 'SUB1':{
   // B is the minuend, A is the subtrahend, and entry denotes borrow-in.
   const c=Number(op.endsWith('1')),n=b-a-c;
   return {newB:(n+2)%2,exit:OUT.SUB0+Number(n<0)};
  }
  case 'CMP0':case 'CMP1':return {newB:b,exit:OUT.CMP0+Number(b<a+Number(op.endsWith('1')))};
  case 'EQ0':case 'EQ1':return {newB:b,exit:OUT.EQ0+Number(op.endsWith('1')&&a===b)};
  case 'SHL0':case 'SHL1':return {newB:Number(op.endsWith('1')),exit:OUT.SHL0+b};
  case 'SHR0':case 'SHR1':return {newB:Number(op.endsWith('1')),exit:OUT.SHR0+b};
  case 'AND':return {newB:a&b,exit:OUT.AND};
  case 'OR':return {newB:a|b,exit:OUT.OR};
  case 'XOR':return {newB:a^b,exit:OUT.XOR};
  default:throw Error('Invalid opcode');
 }
}
function chooseContinuation(op,a){
 const [t0,t1]=[0,1].map(b=>truth(op,a,b));
 if(t0.exit===t1.exit){
  if(t0.newB===0&&t1.newB===1)return E(t0.exit);
  if(t0.newB===t1.newB)return W(t0.newB,t0.exit);
 }
 return R([t0.newB===0?E(t0.exit):W(1,t0.exit),t1.newB===1?E(t1.exit):W(0,t1.exit)]);
}
function intern(list,x){let j=list.findIndex(t=>same(t,x));if(j<0){j=list.length;list.push(x);}return j;}
function callerBank(g,name,callee,returnPorts,callers){
 const banks=returnPorts.map((_,v)=>Array.from({length:callers},(_,j)=>{
  const [scan,base]=g.pair(name+'.bank'+v+'.caller'+j,0);
  const channels=[base],n=returnPorts.length===1?2:3;
  while(channels.length<n)channels.push(...g.duplicate(name+'.marker',channels.shift()));
  return {scan,set:channels[0],restore:channels[1],clear:channels[2]};
 }));
 const entries=banks[0].map(x=>x.set.input);
 for(let j=0;j<callers;j++)for(let v=0;v<banks.length;v++)g.link(banks[v][j].set,v+1<banks.length?banks[v+1][j].set.input:callee);
 returnPorts.forEach((src,v)=>{
  for(const o of src)g.connect(o,banks[v][0].scan.input);
  for(let j=0;j<callers;j++){
   const t=banks[v][j];g.connect(t.scan.outputs[0],t.restore.input);
   g.link(t.restore,j+1<callers?banks[v][j+1].scan.input:exit(OUT.FAULT));
   if(banks.length===2)g.connect(t.scan.outputs[1],banks[1-v][j].clear.input);
  }
 });
 return {entries,finish(v,j,d){if(banks.length===2)g.link(banks[1-v][j].clear,d);else g.connect(banks[v][j].scan.outputs[1],d);}};
}
export function buildFlagLogic(reg){
 const g=new Builder(),regs=[];
 // Instantiate literal unmodified internal topology of the two RegCells.
 // Only their public exits connect to caller-return circuitry.
 for(let k=0;k<2;k++){
  const start=g.bits.length,output=[[],[],[],[]];
  for(let j=0;j<16;j++)g.part((k?'B':'A')+'.'+j,reg.ready0[j]);
  for(let j=0;j<16;j++)for(let p=0;p<3;p++){
   const d=reg.routes[j][p];if(d<32)g.connect([start+j,p],2*start+d);else output[d-32].push([start+j,p]);
  }
  regs.push({start,entries:reg.entries.map(i=>2*start+i),output});
 }
 const [A,B]=regs;
 // Reserve the original external READ/W0/W1 caller at index zero.
 const writes=[[OUT.BW0],[OUT.BW1]],reads=[[E(OUT.BR0),E(OUT.BR1)]];
 const aCalls=[[E(OUT.AR0),E(OUT.AR1)]],shiftCalls=[];
 for(const op of OPS.slice(6)){
  if(op.startsWith('SH')){
   const r=chooseContinuation(op,0);
   if(!r.read)throw Error('Expected real bit transfer');
   shiftCalls.push(intern(reads,r.read));continue;
  }
  const choices=[0,1].map(a=>chooseContinuation(op,a));aCalls.push(choices);
  for(const r of choices)if(r.read)intern(reads,r.read);
 }
 for(const r of [...aCalls.flat(),...reads.flat()])if(Object.hasOwn(r,'write'))intern(writes[r.write],r.exit);
 const ar=callerBank(g,'AR',A.entries[0],A.output.slice(0,2),aCalls.length);
 const br=callerBank(g,'BR',B.entries[0],B.output.slice(0,2),reads.length);
 const bw=[0,1].map(v=>callerBank(g,'BW'+v,B.entries[v+1],[B.output[v+2]],writes[v].length));
 const getIndex=(list,value)=>{const i=list.findIndex(x=>same(x,value));if(i<0)throw Error('Invalid planned continuation');return i;};
 function destination(r){
  if(r.read)return br.entries[getIndex(reads,r.read)];
  if(Object.hasOwn(r,'write'))return bw[r.write].entries[getIndex(writes[r.write],r.exit)];
  if(Object.hasOwn(r,'exit'))return exit(r.exit);
  throw Error('Unrecognized planned continuation');
 }
 for(const [j,choices] of aCalls.entries())for(const v of [0,1])ar.finish(v,j,destination(choices[v]));
 for(const [j,choices] of reads.entries())for(const v of [0,1])br.finish(v,j,destination(choices[v]));
 for(const v of [0,1])for(const [j,ret] of writes[v].entries())bw[v].finish(0,j,exit(ret));
 for(const o of A.output[2])g.connect(o,exit(OUT.AW0));
 for(const o of A.output[3])g.connect(o,exit(OUT.AW1));
 const entries=[ar.entries[0],A.entries[1],A.entries[2],br.entries[0],bw[0].entries[0],bw[1].entries[0],...ar.entries.slice(1),...shiftCalls.map(j=>br.entries[j])];
 if(g.wires.some(row=>row.some(d=>d===-1)))throw Error('Unwired leaf');
 const n=g.bits.length,wire=Int32Array.from(g.wires.flat()),markerReady=g.bits.slice(32);
 const code=d=>d>=0?d:2*n+(-2-d);
 const routes=g.wires.map(ws=>ws.map(code));
 const continuation=regs.map(r=>r.output.map(src=>{
  const u=src.map(([s,o])=>routes[s][o]);if(new Set(u).size!==1)throw Error('Split register output');return u[0];
 }));
 const ready=(a,b)=>Uint8Array.from([...(a?reg.ready1:reg.ready0),...(b?reg.ready1:reg.ready0),...markerReady]);
 return {sites:n,wire,routes,entries,markerReady,continuation,ready,names:g.names,
  plan:{aCalls,reads,writes}};
}
// Runtime: one local S/L transition and one real destination lookup only.
export function executeFlagLogic(g,bits,op){
 let cursor=g.entries[op],trace=[],S=0,L=0;
 while(cursor>=0){
  if(trace.length>=10000)throw Error('Missed first exit');
  if(cursor>=2*bits.length)throw Error('Invalid inlet');
  const event=crossSL(g.wire,bits,cursor);trace.push(event);
  cursor=event.next;if(event.entrance==='L')L++;else S++;
 }
 return {bits,exit:-2-cursor,S,L,trace,visits:trace.length,charged:2*S+12*L};
}
