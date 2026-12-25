// One fixed word circuit for ADD/SUB/AND/OR/XOR. Distinct completion
// rails select the actual next-digit physical entrance. Only the initial
// typed public entrance is externally selected; no host recovers the op.
import {buildFlagLogic} from './register-flag-logic.mjs';
import {crossSL} from './sl-network.mjs';
const exit=i=>-2-i;
const readBit=(x,i)=>Math.floor(x/2**i)%2;
function code(mode,flag){
 switch(mode){
  case 'add':return 6+flag;
  case 'sub':return 11+flag;
  case 'and':return 8;
  case 'or':return 9;
  case 'xor':return 10;
  case 'cmp':return 13+flag;
  case 'eq':return 15+flag;
  case 'shl':return 17+flag;
  case 'shr':return 19+flag;
  default:throw Error('Unknown operation');
 }
}
export function buildFlagWord(width,reg){
 if(!Number.isInteger(width)||width<1||width>24)throw Error('Width out of range');
 const cell=buildFlagLogic(reg),n=cell.sites,wire=new Int32Array(3*n*width),names=[];
 for(let k=0;k<width;k++){
  const i=width-1-k,at=(j,cursor)=>2*n*j+cursor;
  for(let s=0;s<n;s++)for(let p=0;p<3;p++){
   const d=cell.wire[s*3+p];let target;
   if(d>=0)target=at(k,d);
   else{
    const out=-2-d;
    if(out<8)target=exit(16+8*k+out);
    else if(out<10)target=k===0?exit(out-8):at(k-1,cell.entries[6+out-8]);
    else if(out<13)target=k===0?exit(4+out-10):at(k-1,cell.entries[8+out-10]);
    else if(out<15)target=k===0?exit(2+out-13):at(k-1,cell.entries[11+out-13]);
    else if(out<17)target=k===0?exit(7+out-15):at(k-1,cell.entries[13+out-15]);
    else if(out<19)target=k===0?exit(9+out-17):at(k-1,cell.entries[15+out-17]);
    else if(out<21)target=k===0?exit(11+out-19):at(k-1,cell.entries[17+out-19]);
    else if(out<23)target=k===width-1?exit(13+out-21):at(k+1,cell.entries[19+out-21]);
    else target=exit(15);
   }
   wire[3*(k*n+s)+p]=target;
  }
  names.push(...cell.names.map(name=>'digit'+i+'.'+name));
 }
 const entry=(mode,flag)=>{if(flag!==0&&flag!==1)throw Error('Invalid flag');return 2*n*(mode==='shr'?0:width-1)+cell.entries[code(mode,flag)];};
 const localEntry=(digit,op)=>{if(!Number.isInteger(digit)||digit<0||digit>=width||op<0||op>5||!Number.isInteger(op))throw Error('Invalid external R/W');return 2*n*(width-1-digit)+cell.entries[op];};
 const ready=(a,b)=>{
  if(!Number.isInteger(a)||!Number.isInteger(b)||a<0||b<0||a>=2**width||b>=2**width)throw Error('Invalid operands');
  const bits=new Uint8Array(n*width);
  for(let k=0;k<width;k++){const i=width-1-k;bits.set(cell.ready(readBit(a,i),readBit(b,i)),k*n);}
  return bits;
 };
 const entries=[entry('add',0),entry('add',1),entry('sub',0),entry('sub',1),entry('and',0),entry('or',0),entry('xor',0),entry('cmp',0),entry('cmp',1),entry('eq',0),entry('eq',1),entry('shl',0),entry('shl',1),entry('shr',0),entry('shr',1)];
 for(let k=0;k<width;k++)for(let j=0;j<6;j++)entries.push(localEntry(width-1-k,j));
 return {sites:n*width,wire,names,width,cell,entry,entries,localEntry,ready,terminalCount:16+8*width};
}
export function executeWord(g,bits,cursor){
 let trace=[],S=0,L=0;
 while(cursor>=0){
  if(trace.length>=1000000)throw Error('Missed first exit');
  const e=crossSL(g.wire,bits,cursor);trace.push(e);cursor=e.next;e.entrance==='L'?L++:S++;
 }
 return {bits,trace,exit:-2-cursor,S,L,visits:S+L,charged:2*S+12*L};
}
