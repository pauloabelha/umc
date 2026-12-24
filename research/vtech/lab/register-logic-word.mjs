// Word composition of the shared 208-site RegLogic cell. ADD and SUB
// completion rails carry the operation identity and the actual flag;
// a logic completion is deliberately exposed, not guessed by the host.
import {buildRegLogic,OPS} from './register-logic-alu.mjs';
import {crossSL} from './sl-network.mjs';
const exit=i=>-2-i;
const readBit=(x,i)=>Math.floor(x/2**i)%2;
export function buildRegLogicWord(width,reg){
 if(!Number.isInteger(width)||width<1||width>24)throw Error('Width out of range');
 const cell=buildRegLogic(reg),n=cell.sites,wire=new Int32Array(3*n*width),names=[];
 for(let k=0;k<width;k++){
  const i=width-1-k;
  const at=(j,cursor)=>2*n*j+cursor;
  for(let s=0;s<n;s++)for(let p=0;p<3;p++){
   const d=cell.wire[s*3+p];let target;
   if(d>=0)target=at(k,d);
   else {
    const out=-2-d;
    if(out<8)target=exit(5+9*k+out);
    else if(out<10)target=k===0?exit(out-8):at(k-1,cell.entries[6+out-8]);
    else if(out===10)target=exit(5+9*k+8);
    else if(out<13)target=k===0?exit(2+out-11):at(k-1,cell.entries[11+out-11]);
    else target=exit(4);
   }
   wire[3*(k*n+s)+p]=target;
  }
  names.push(...cell.names.map(name=>'digit'+i+'.'+name));
 }
 const entry=(mode,flag)=>2*n*(width-1)+cell.entries[(mode==='add'?6:11)+flag];
 const localEntry=(digit,op)=>2*n*(width-1-digit)+cell.entries[op];
 const ready=(a,b)=>{
  const bits=new Uint8Array(n*width);
  for(let k=0;k<width;k++){
   const i=width-1-k;bits.set(cell.ready(readBit(a,i),readBit(b,i)),k*n);
  }return bits;
 };
 return {sites:n*width,wire,names,width,cell,entry,localEntry,ready,terminalCount:5+9*width};
}
// No arithmetic semantics are used in this function.
export function executeWord(g,bits,cursor){
 let trace=[],S=0,L=0;
 while(cursor>=0){
  if(trace.length>=1000000)throw Error('Missed first exit');
  const e=crossSL(g.wire,bits,cursor);trace.push(e);cursor=e.next;e.entrance==='L'?L++:S++;
 }
 return {bits,trace,exit:-2-cursor,S,L,visits:S+L,charged:2*S+12*L};
}
