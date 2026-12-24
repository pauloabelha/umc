import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {buildRegLogicWord,executeWord} from './register-logic-word.mjs';
import {OneBarrelNet,compareCrossing,equalBits,randomOrder} from './one-barrel-net.mjs';
const reg=JSON.parse(readFileSync(process.argv[2]??new URL('./register-cell.json',import.meta.url),'utf8'));
const bit=(w,i)=>Math.floor(w/2**i)%2;
function expected(w,a,b,c,mode){
 const n=mode==='add'?a+b+c:b-a-c,m=2**w;
 let s=0,flag=c;
 for(let i=0;i<w;i++){
  const x=bit(a,i),y=bit(b,i);
  s+=mode==='add'?(flag?(x?30:75):(x?69:24)):(flag?(x?60:121):(x?115:54));
  flag=mode==='add'?Number(x+y+flag>=2):Number(y<x+flag);
 }
 return {b:(n+m)%m,exit:mode==='add'?Number(n>=m):2+Number(n<0),s};
}
function check(g,mode,a,b,c,initial=g.ready(a,b)){
 const r=executeWord(g,initial, g.entry(mode,c)),e=expected(g.width,a,b,c,mode);
 assert.equal(r.exit,e.exit);assert.ok(equalBits(r.bits,g.ready(a,e.b)));assert.equal(r.S,e.s);assert.equal(r.L,e.s);return {...r,newB:e.b};
}
let tested=0,visits=0;
for(let w=1;w<=5;w++){
 const g=buildRegLogicWord(w,reg),m=2**w;
 for(const mode of ['add','sub'])for(let a=0;a<m;a++)for(let b=0;b<m;b++)for(let c=0;c<2;c++){
  const r=check(g,mode,a,b,c);tested++;visits+=r.visits;
 }
}
let lowerRuns=0,actual=0,owed=0,required=0;
const g=buildRegLogicWord(8,reg),random=randomOrder(111);
for(let k=0;k<100;k++){
 const mode=k%2?'add':'sub',c=k%3?0:1,a=Math.floor(random()*256),b=Math.floor(random()*256),start=g.ready(a,b),r=check(g,mode,a,b,c,start.slice());
 const x=new OneBarrelNet(g.wire,start,g.entry(mode,c),{terminalCount:g.terminalCount,priority:k%2?'control':'random',idle:'hold'});
 for(const e of r.trace)compareCrossing(e,x.step());assert.ok(equalBits(x.bits,r.bits));assert.equal(x.cursor,-2-r.exit);
 assert.equal(x.contacts+x.debt,r.charged);lowerRuns++;actual+=x.contacts;owed+=x.debt;required+=r.charged;
}
console.log({tested,visits,lowerRuns,actual,owed,required});
