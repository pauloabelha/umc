// Wrap the existing 208-site unified RegLogic with a real caller mark
// for the three distinct logic operations. The old internal graph is
// unchanged. Only its shared LOGIC completion joins the marker scan.
import {Builder,crossSL} from './sl-network.mjs';
import {buildRegLogic,OPS} from './register-logic-alu.mjs';
const exit=i=>-2-i;
const LOGIC=10,FAULT=15;
const remap=e=>e<=9?e:e+2; // old 11/12 borrow become 13/14, old fault13→15
export function buildLogicWrap(reg){
 const base=buildRegLogic(reg),g=new Builder();
 for(let i=0;i<base.sites;i++)g.part(base.names[i],i<32?base.ready(0,0)[i]:base.markerReady[i-32]);
 const marks=Array.from({length:3},(_,j)=>{
  const [scan,blind]=g.pair('logic.caller'+j,0);
  const [set,restore]=g.duplicate('logic.return'+j,blind);
  return {scan,set,restore};
 });
 // Preserve each original internal wire and redirect only public exits.
 for(let i=0;i<base.sites;i++)for(let p=0;p<3;p++){
  const d=base.wire[3*i+p],e=-2-d;
  g.connect([i,p],d>=0?d:e===LOGIC?marks[0].scan.input:exit(remap(e)));
 }
 for(let j=0;j<3;j++){
  const m=marks[j];
  g.link(m.set,base.entries[8+j]);
  g.connect(m.scan.outputs[0],m.restore.input);
  g.link(m.restore,j<2?marks[j+1].scan.input:exit(FAULT));
  g.connect(m.scan.outputs[1],exit(LOGIC+j));
 }
 if(g.wires.some(r=>r.some(v=>v===-1)))throw Error('Unwired leaf');
 const entries=base.entries.map((v,j)=>j>=8&&j<=10?marks[j-8].set.input:v);
 const markerReady=g.bits.slice(base.sites),n=g.bits.length;
 const wire=Int32Array.from(g.wires.flat()),routes=g.wires.map(r=>r.map(d=>d>=0?d:2*n+(-2-d)));
 const ready=(a,b)=>Uint8Array.from([...base.ready(a,b),...markerReady]);
 return {sites:n,names:g.names,wire,routes,entries,markerReady,ready,base,
  scanEntry:marks[0].scan.input,terminalCount:16};
}
export function executeWrap(g,bits,op){
 let cursor=g.entries[op],trace=[],S=0,L=0;
 while(cursor>=0){
  if(trace.length>=10000)throw Error('Missed first exit');
  if(cursor>=2*bits.length)throw Error('Invalid inlet');
  const event=crossSL(g.wire,bits,cursor);trace.push(event);
  cursor=event.next;if(event.entrance==='L')L++;else S++;
 }
 return {bits,exit:-2-cursor,S,L,trace,visits:trace.length,charged:2*S+12*L};
}
