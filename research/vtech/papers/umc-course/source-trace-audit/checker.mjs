import assert from 'node:assert/strict';
import {assemble,OP} from '../engine/assemblyc.mjs';
import {expression} from './reference.mjs';

function sameSpan(a,b){return a.start===b.start&&a.end===b.end;}
export function checkTrace(source,m,actual) {
 assert.deepEqual(m.variables,source.variables);assert.equal(m.initialData,source.initialData);
 const words=assemble(m.architecture,m.assembly),steps=[];
 let at={pc:0,data:m.initialData,halt:false};
 for(const after of actual.steps){
  assert.ok(!at.halt&&words[at.pc],'invalid instruction entry');const w=words[at.pc],old=(at.data>>w.addr)&1;
  const expected=w.op===OP.HALT?{pc:null,data:at.data,halt:true}:{pc:w.op===OP.JMP?w.lo:old?w.hi:w.lo,data:w.op===OP.TGL?at.data^(1<<w.addr):at.data,halt:false};
  assert.deepEqual(after,expected,'invalid instruction transition');steps.push({pc:at.pc,w,before:at.data,after:after.data,old});at=after;
 }
 assert.deepEqual(at,actual.final);assert.ok(at.halt);assert.equal(at.data,source.final);
 const dataAt=i=>i===0?m.initialData:steps[i-1].after;
 const truth=(event,mask,bits)=>{
  for(let image=0;image<2**m.architecture.dataBits;image++)if((image&mask)===bits&&Boolean(expression(event.condition,image,source.variables))!==event.decision)return false;
  return true;
 };
 function ends(e,i){
  if(dataAt(i)!==e.before)return [];
  const result=[];let tested=0,bits=0,flipped=0;
  if(e.kind==='guard'&&truth(e,0,0))result.push(i);
  if(e.kind==='mutation'&&e.before===e.after)result.push(i);
  for(let j=i;j<steps.length;j++){
   const s=steps[j];if(!m.origins[s.pc]?.some(span=>sameSpan(span,e.span)))break;
   if(e.kind==='halt'){if(s.w.op===OP.HALT&&j===i&&s.after===e.after)result.push(j+1);break;}
   if(s.w.op===OP.HALT)break;
   const bit=1<<s.w.addr;
   if(e.kind==='guard'){
    if(s.w.op===OP.TGL)break;
    if(s.w.op===OP.TEST){tested|=bit;if(s.old)bits|=bit;}
    if(s.after===e.after&&truth(e,tested,bits))result.push(j+1);
   }else{
    if(s.w.op===OP.TEST&&!(bit&e.mask))break;
    if(s.w.op===OP.TGL){if(!(bit&e.mask)||(flipped&bit)||!(bit&(e.before^e.after)))break;flipped|=bit;}
    if(s.after===e.after&&flipped===(e.before^e.after))result.push(j+1);
   }
  }return result;
 }
 // Dynamic programming counts partitions (saturating at two) and records one.
 let frontier=new Map([[0,{count:1,path:[]}]]);
 for(const e of source.events){
  const next=new Map();for(const [at,w] of frontier)for(const end of ends(e,at)){
   const old=next.get(end);next.set(end,{count:Math.min(2,w.count+(old?.count??0)),path:old?.path??[...w.path,[at,end]]});
  }
  assert.ok(next.size,`no matching source event ${e.kind} at ${e.span.start}`);frontier=next;
 }
 const witness=frontier.get(steps.length);assert.ok(witness,'unconsumed instructions');return {unique:witness.count===1,events:source.events.map((e,k)=>({...e,range:witness.path[k]})),instructions:steps.length};
}
