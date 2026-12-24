import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {buildFullLogicWord,executeWord} from './register-logic-full-word.mjs';
import {OneBarrelNet,compareCrossing,equalBits,randomOrder} from './one-barrel-net.mjs';
const reg=JSON.parse(readFileSync(process.argv[2]??new URL('./register-cell.json',import.meta.url),'utf8'));
const bit=(w,i)=>Math.floor(w/2**i)%2;
const ops=['add','sub','and','or','xor'];
function expected(w,a,b,c,mode){
 const n=mode==='add'?a+b+c:mode==='sub'?b-a-c:mode==='and'?a&b:mode==='or'?a|b:a^b,m=2**w;
 let s=0,flag=c;
 for(let i=0;i<w;i++){
  const x=bit(a,i),y=bit(b,i);
  switch(mode){
   case 'add':s+=flag?(x?30:75):(x?69:24);flag=Number(x+y+flag>=2);break;
   case 'sub':s+=flag?(x?60:125):(x?119:54);flag=Number(y<x+flag);break;
   case 'and':s+=x?36:y?53:48;flag=0;break;
   case 'or':s+=x?(y?54:59):42;flag=0;break;
   case 'xor':s+=x?103:48;flag=0;break;
  }
 }
 return {b:(n+m)%m,exit:mode==='add'?Number(n>=m):mode==='sub'?2+Number(n<0):4+ops.indexOf(mode)-2,s};
}
function check(g,mode,a,b,c,initial=g.ready(a,b)){
 const r=executeWord(g,initial,g.entry(mode,c)),e=expected(g.width,a,b,c,mode);
 assert.equal(r.exit,e.exit);assert.ok(equalBits(r.bits,g.ready(a,e.b)));assert.equal(r.S,e.s);assert.equal(r.L,e.s);return {...r,newB:e.b};
}
let tested=0,visits=0;
for(let w=1;w<=5;w++){
 const g=buildFullLogicWord(w,reg),m=2**w;
 for(const mode of ops)for(let a=0;a<m;a++)for(let b=0;b<m;b++)for(let c=0;c<(ops.indexOf(mode)<2?2:1);c++){
  const r=check(g,mode,a,b,c);tested++;visits+=r.visits;
 }
}
const g=buildFullLogicWord(8,reg),rng=randomOrder(341);
let a=0,b=173,bits=g.ready(a,b),lower=null,cost=0,mixed=0;
const policies=[{priority:'control',idle:'hold'},{priority:'helper',idle:'drain'},{priority:'random',idle:'random'}];
const localOps=[0,1,2,3,4,5];
const put=(x,i,v)=>x+(v-bit(x,i))*2**i;
function localExpected(p){
 const k=Math.floor((p-7)/6),i=7-k,op=localOps[(p-7)%6],x=bit(a,i),y=bit(b,i);
 let aa=x,bb=y,out,n;
 switch(op){
  case 0:out=x;n=18;break;
  case 1:aa=0;out=2;n=x?9:4;break;
  case 2:aa=1;out=3;n=x?4:9;break;
  case 3:out=4+y;n=18;break;
  case 4:bb=0;out=6;n=y?13:8;break;
  case 5:bb=1;out=7;n=y?8:13;break;
 }
 return {a:put(a,i,aa),b:put(b,i,bb),exit:8+8*k+out,s:n};
}
const modes=['add','add','sub','sub','and','or','xor'];
for(let j=0;j<350;j++){
 const p=j%3?Math.floor(rng()*7):7+Math.floor(rng()*(g.entries.length-7));
 const entry=g.entries[p],policy={...policies[j%3],seed:j+3,terminalCount:g.terminalCount};
 if(lower){const s=lower.snapshot();assert.ok(s.cursor<0);lower=OneBarrelNet.restore(g.wire,{...s,cursor:entry},policy);assert.ok(equalBits(lower.stages,s.stages));}
 else lower=new OneBarrelNet(g.wire,bits,entry,policy);
 const e=p<7?{...expected(8,a,b,p<4?p&1:0,modes[p]),a}:localExpected(p);
 const r=executeWord(g,bits,entry);
 assert.equal(r.exit,e.exit);assert.ok(equalBits(r.bits,g.ready(e.a,e.b)));assert.equal(r.S,e.s);assert.equal(r.L,e.s);
 for(const ev of r.trace)compareCrossing(ev,lower.step());
 assert.equal(lower.cursor,-2-r.exit);assert.ok(equalBits(lower.bits,r.bits));a=e.a;b=e.b;bits=r.bits;cost+=r.charged;mixed++;
}
assert.equal(lower.contacts+lower.debt,cost);
// Deliberately merge XOR completion into AND at one low digit; a real
// subsequent word operation would then fail by distinct result/terminal.
{
 const p=buildFullLogicWord(2,reg),r=check(p,'xor',3,0,0);
 const bad=p.wire.slice(),lowLast=r.trace.find(e=>(e.site>=p.cell.sites&&e.next>=0&&e.next<2*p.cell.sites));
 assert.ok(lowLast);bad[lowLast.site*3+lowLast.out]=p.cell.entries[8];
 assert.throws(()=>check({...p,wire:bad},'xor',3,0,0));
}
console.log({tested,visits,mixed,mixedCrossings:lower.calls,mixedActual:lower.contacts,mixedOwed:lower.debt,mixedRequired:cost});
console.log('PASS deliberate merged XOR/AND completion rejection');
