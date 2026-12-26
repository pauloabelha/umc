import assert from 'node:assert/strict';
import {parseMarbleC} from '../engine/marblec.mjs';

export function expression(e,data,variables) {
 const value=x=>expression(x,data,variables);
 switch(e.tag){
 case 'number':return e.value;
 case 'var':{const {offset,width}=variables[e.name];return (data>>offset)&((1<<width)-1);}
 case 'not':return !value(e.e);
 case 'and':return value(e.a)&&value(e.b);
 case 'or':return value(e.a)||value(e.b);
 case '==':return value(e.a)===value(e.b);
 case '!=':return value(e.a)!==value(e.b);
 default:throw Error(e.tag);
 }
}
export function sourceTrace(source,architecture) {
 const ast=parseMarbleC(source),variables={},events=[];
 let data=0,offset=0,halted=false;
 for(const d of ast.declarations){
  const width={bit:1,u4:4,u8:8}[d.type];
  assert.ok(!Object.hasOwn(variables,d.name));assert.ok(d.value>=0&&d.value<2**width);
  variables[d.name]={offset,width,type:d.type};data+=d.value*2**offset;offset+=width;
 }
 assert.ok(offset<=architecture.dataBits);const initialData=data;
 function push(event){assert.ok(events.length<10000,'source fuel');events.push(event);}
 function guard(s){const decision=Boolean(expression(s.cond,data,variables));push({kind:'guard',span:s.span,condition:s.cond,decision,before:data,after:data});return decision;}
 function sequence(body){for(const s of body){if(halted)return;
  if(s.tag==='if'){sequence(guard(s)?s.yes:s.no);continue;}
  if(s.tag==='while'){while(!halted&&guard(s))sequence(s.body);continue;}
  if(s.tag==='halt'){push({kind:'halt',span:s.span,before:data,after:data});halted=true;continue;}
  const {offset,width}=variables[s.name],modulus=2**width,mask=(modulus-1)<<offset,before=data,old=(data&mask)>>offset;
  let next;
  switch(s.tag){case 'flip':assert.equal(width,1);next=1-old;break;case 'inc':next=(old+1)%modulus;break;case 'dec':next=(old+modulus-1)%modulus;break;case 'assign':next=s.value;break;default:throw Error(s.tag);}
  assert.ok(next>=0&&next<modulus);data=(data&~mask)|(next<<offset);
  push({kind:'mutation',tag:s.tag,name:s.name,mask,span:s.span,before,after:data});
 }}
 sequence(ast.body);assert.ok(halted);return {variables,initialData,events,final:data};
}
