// MarbleC 0.1: a deliberately bounded, typed C-like source language.
// Compilation only produces a bit image and actual BitCPU assembly words.
import {assemble,encodeProgram} from './assemblyc.mjs';
const keywords=new Set(['bit','u4','u8','if','else','while','halt','flip','goto']);
function tokenize(src){
 const out=[];let i=0;while(i<src.length){
  const rest=src.slice(i),skip=rest.match(/^(?:\s+|\/\/[^\n]*|\/\*[\s\S]*?\*\/)/);if(skip){i+=skip[0].length;continue;}
  const m=rest.match(/^(?:[A-Za-z_]\w*|\d+|==|!=|&&|\|\||\+\+|--|[(){};:=!])/);
  if(!m)throw Error('Unexpected character at '+i+': '+src[i]);out.push({v:m[0],offset:i});i+=m[0].length;
 }out.push({v:'<eof>',offset:i});return out;
}
export function parseMarbleC(source){
 const tokens=tokenize(source);let p=0;const peek=()=>tokens[p].v;
 const eat=v=>{if(peek()===v){p++;return true;}return false;};
 const fail=msg=>{throw Error(msg+' at character '+tokens[p].offset);};
 const need=v=>{if(!eat(v))fail('Expected '+v+', got '+peek());};
 const integer=()=>{if(!/^\d+$/.test(peek()))fail('Expected integer');const n=Number(tokens[p++].v);if(!Number.isSafeInteger(n))fail('Integer too large');return n;};
 const name=()=>{if(!/^[A-Za-z_]\w*$/.test(peek())||keywords.has(peek()))fail('Expected variable name');return tokens[p++].v;};
 const atoms=()=>{if(eat('(')){const e=expr();need(')');return e;}if(eat('!'))return {tag:'not',e:atoms()};if(/^\d+$/.test(peek()))return {tag:'number',value:integer()};return {tag:'var',name:name()};};
 const cmp=()=>{let e=atoms();if(peek()==='=='||peek()==='!='){const op=tokens[p++].v;e={tag:op,a:e,b:atoms()};}return e;};
 const and=()=>{let e=cmp();while(eat('&&'))e={tag:'and',a:e,b:cmp()};return e;};
 const expr=()=>{let e=and();while(eat('||'))e={tag:'or',a:e,b:and()};return e;};
 const block=()=>{need('{');const body=[];while(!eat('}')){if(peek()==='<eof>')fail('Unclosed block');body.push(stmt());}return body;};
 const stmtBody=()=>{
  if(eat('if')){need('(');const cond=expr();need(')');const yes=block();let no=[];if(eat('else'))no=peek()==='if'?[stmt()]:block();return {tag:'if',cond,yes,no};}
  if(eat('while')){need('(');const cond=expr();need(')');return {tag:'while',cond,body:block()};}
  if(eat('goto')){const target=name();need(';');return {tag:'goto',target};}
  if(eat('halt')){need('(');need(')');need(';');return {tag:'halt'};}
  if(eat('flip')){need('(');const x=name();need(')');need(';');return {tag:'flip',name:x};}
  const x=name();if(eat(':'))return {tag:'label',name:x};if(eat('++')){need(';');return {tag:'inc',name:x};}if(eat('--')){need(';');return {tag:'dec',name:x};}
  need('=');const value=integer();need(';');return {tag:'assign',name:x,value};
 };
 const stmt=()=>{const start=tokens[p].offset,node=stmtBody(),last=tokens[p-1];return {...node,span:{start,end:last.offset+last.v.length}};};
 const declarations=[];while(['bit','u4','u8'].includes(peek())){
  const type=tokens[p++].v,x=name(),value=eat('=')?integer():0;need(';');declarations.push({type,name:x,value});
 }
 const body=[];while(peek()!=='<eof>')body.push(stmt());
 // The teaching dialect supports explicit forward jumps at top level.
 // This bounded restriction keeps source execution and control transfer clear.
 const labels=new Map();
 function checkNested(statements){for(const s of statements){
  if(s.tag==='goto'||s.tag==='label')throw Error('goto and labels must be top-level');
  if(s.tag==='if'){checkNested(s.yes);checkNested(s.no);}
  if(s.tag==='while')checkNested(s.body);
 }}
 body.forEach((s,i)=>{if(s.tag==='label'){if(labels.has(s.name))throw Error('Duplicate label '+s.name);labels.set(s.name,i);}
  if(s.tag==='if'){checkNested(s.yes);checkNested(s.no);}if(s.tag==='while')checkNested(s.body);
 });
 body.forEach((s,i)=>{if(s.tag==='goto'&&!(labels.has(s.target)&&labels.get(s.target)>i))throw Error('goto must target a later top-level label: '+s.target);});
 return {declarations,body};
}
export function emitMarbly(src,{dataBits=4,slots=8}={}){
 const ast=parseMarbleC(src),vars=new Map();let offset=0,data=0;
 for(const d of ast.declarations){const width={bit:1,u4:4,u8:8}[d.type];if(vars.has(d.name))throw Error('Duplicate declaration '+d.name);if(!Number.isSafeInteger(d.value)||d.value>=2**width)throw Error('Value does not fit '+d.type);if(offset+width>dataBits)throw Error('Allocation exceeds '+dataBits+' data bits');vars.set(d.name,{offset,width,type:d.type});data+=d.value*2**offset;offset+=width;}
 const lookup=x=>{if(!vars.has(x))throw Error('Undefined variable '+x);return vars.get(x);};
 const ir=[],memo=new Map(),labels=new Map();let origin=null;
 for(const s of ast.body)if(s.tag==='label')labels.set(s.name,ir.push({alias:null})-1);
 const mark=id=>{if(origin&&!ir[id].origins.some(s=>s.start===origin.start&&s.end===origin.end))ir[id].origins.push(origin);return id;};
 const node=(op,bit=0,z=-1,o=-1)=>{if(op==='TEST'&&z===o)return z;const key=JSON.stringify([op,bit,z,o]);if(memo.has(key))return mark(memo.get(key));const id=ir.length;ir.push({op,bit,z,o,origins:[]});memo.set(key,id);return mark(id);};
 const halt=node('HALT'),test=(b,z,o)=>node('TEST',b,z,o),flip=(b,next)=>node('TGL',b,next,next);
 function condition(e,yes,no){
  if(e.tag==='not')return condition(e.e,no,yes);
  if(e.tag==='and')return condition(e.a,condition(e.b,yes,no),no);
  if(e.tag==='or')return condition(e.a,yes,condition(e.b,yes,no));
  if(e.tag==='number')return e.value?yes:no;
  if(e.tag==='var')return condition({tag:'!=',a:e,b:{tag:'number',value:0}},yes,no);
  if(e.tag==='=='||e.tag==='!='){
   let a=e.a,b=e.b;if(a.tag==='number'&&b.tag==='var')[a,b]=[b,a];
   if(a.tag!=='var'||b.tag!=='number')throw Error('Comparison requires a variable and a constant');
   const v=lookup(a.name);if(b.value>=2**v.width)throw Error('Comparison constant out of range');
   if(e.tag==='!=')[yes,no]=[no,yes];let q=yes;for(let i=v.width-1;i>=0;i--)q=(b.value>>i)&1?test(v.offset+i,no,q):test(v.offset+i,q,no);return q;
  }throw Error('Unsupported condition');
 }
 function seq(body,next){for(let i=body.length-1;i>=0;i--)next=stmt(body[i],next);return next;}
 function stmt(s,next){const parent=origin;origin=s.span;try{return stmtBody(s,next);}finally{origin=parent;}}
 function stmtBody(s,next){
  if(s.tag==='halt')return mark(halt);
  if(s.tag==='label'){ir[labels.get(s.name)].alias=next;return next;}
  if(s.tag==='goto'){const t=labels.get(s.target);return node('JMP',0,t,t);}
  if(s.tag==='if')return condition(s.cond,seq(s.yes,next),seq(s.no,next));
  if(s.tag==='while'){
   const anchor=ir.push({alias:null})-1,body=seq(s.body,anchor);let guard=condition(s.cond,body,next);
   if(guard===anchor)guard=node('JMP',0,anchor,anchor);
   ir[anchor].alias=guard;return anchor;
  }
  const v=lookup(s.name);
  if(s.tag==='flip'){if(v.width!==1)throw Error('flip requires bit');return flip(v.offset,next);}
  if(s.tag==='inc'||s.tag==='dec'){
   let q=next;for(let i=v.width-1;i>=0;i--)q=s.tag==='inc'?node('TGL',v.offset+i,next,q):node('TGL',v.offset+i,q,next);return q;
  }
  if(s.tag==='assign'){
   if(!Number.isSafeInteger(s.value)||s.value>=2**v.width)throw Error('Assignment out of range');
   let q=next;for(let i=v.width-1;i>=0;i--){const f=flip(v.offset+i,q);q=(s.value>>i)&1?test(v.offset+i,f,q):test(v.offset+i,q,f);}return q;
  }throw Error('Unsupported statement '+s.tag);
 }
 const start=seq(ast.body,halt);
 function resolve(n){const seen=new Set();while(Object.hasOwn(ir[n],'alias')){if(seen.has(n))throw Error('Empty alias cycle');seen.add(n);n=ir[n].alias;}return n;}
 const order=[],pc=new Map();function visit(n){n=resolve(n);if(pc.has(n))return;pc.set(n,order.length);order.push(n);const a=ir[n];if(a.op!=='HALT'){visit(a.z);if(a.op!=='JMP')visit(a.o);}}
 visit(start);if(order.length>slots)throw Error('Program requires '+order.length+' words; hardware has '+slots);
 const assembly=order.map((id,i)=>{const a=ir[id],z=a.op==='HALT'?0:pc.get(resolve(a.z)),o=a.op==='HALT'||a.op==='JMP'?0:pc.get(resolve(a.o));return 'I'+i+': '+(a.op==='HALT'?'HALT':a.op==='JMP'?'JMP I'+z:a.op+' '+a.bit+', I'+z+', I'+o);}).join('\n');
 return Object.freeze({assembly,initialData:data,variables:Object.fromEntries(vars),words:order.length,allocatedBits:offset,origins:Object.freeze(Array.from({length:slots},(_,i)=>Object.freeze((i<order.length?ir[order[i]].origins:[]).slice().sort((a,b)=>a.start-b.start||a.end-b.end))))});
}
// Legacy driver: keep public UI compatibility. The strict staged compiler
// consumes emitMarbly's assembly artifact, not this convenience bundle.
export function compileMarbleC(src,{dataBits=4,slots=8}={}){
 const emitted=emitMarbly(src,{dataBits,slots}),arch={dataBits,slots};
 const program=assemble(arch,emitted.assembly),rom=encodeProgram(arch,program);
 return Object.freeze({...emitted,program,rom});
}
export const EXAMPLES=Object.freeze({increment:'u4 count = 7;\ncount++;\nhalt();',countdown:'u4 count = 7;\nwhile (count != 0) {\n  count--;\n}\nhalt();',conditional:'bit a = 1;\nbit b = 0;\nif (a && !b) {\n  flip(b);\n}\nhalt();'});
