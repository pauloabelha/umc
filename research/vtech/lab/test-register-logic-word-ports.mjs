import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {buildTypedRegLogicWord,externalOps} from './register-logic-word-ports.mjs';
import {executeWord} from './register-logic-word.mjs';
import {OneBarrelNet,compareCrossing,equalBits,randomOrder} from './one-barrel-net.mjs';
const reg=JSON.parse(readFileSync(process.argv[2]??new URL('./register-cell.json',import.meta.url),'utf8'));
const rows=readFileSync(process.argv[3],'utf8').trim().split('\n');let publicPorts=0;
for(const row of rows){
 const [n,ports]=row.split('|');const p=buildTypedRegLogicWord(Number(n),reg);
 assert.deepEqual(p.entries,ports.split(',').map(Number));publicPorts+=p.entries.length;
}
assert.equal(rows.length,24);
console.log('PASS all 24 supported widths exact typed public entry list:',publicPorts,'ports');
const w=8,m=2**w,g=buildTypedRegLogicWord(w,reg),random=randomOrder(293);
let a=13,b=207,bits=g.ready(a,b),lower=null,cost=0;const kinds=new Map();
const bit=(x,i)=>Math.floor(x/2**i)%2,put=(x,i,v)=>x+(v-bit(x,i))*2**i;
function localSpec(op,aa,bb){
 switch(op){
  case 0:return [aa,bb,aa,18];
  case 1:return [0,bb,2,aa?9:4];
  case 2:return [1,bb,3,aa?4:9];
  case 3:return [aa,bb,4+bb,18];
  case 4:return [aa,0,6,bb?13:8];
  case 5:return [aa,1,7,bb?8:13];
  case 8:return [aa,aa&bb,8,aa?36:bb?53:48];
  case 9:return [aa,aa|bb,8,aa?bb?54:59:42];
  case 10:return [aa,aa^bb,8,aa?95:48];
 }
}
function expected(p){
 if(p<4){
  const mode=p<2?'add':'sub',c=p&1,n=mode==='add'?a+b+c:b-a-c;let f=c,k=0;
  for(let i=0;i<w;i++){
   const x=bit(a,i),y=bit(b,i);k+=mode==='add'?(f?(x?30:75):(x?69:24)):(f?(x?60:121):(x?115:54));
   f=mode==='add'?Number(x+y+f>=2):Number(y<x+f);
  }
  return {a,b:(n+m)%m,out:mode==='add'?Number(n>=m):2+Number(n<0),k};
 }
 const physical=Math.floor((p-4)/9),i=w-1-physical,op=externalOps[(p-4)%9];
 const [aa,bb,out,k]=localSpec(op,bit(a,i),bit(b,i));
 return {a:put(a,i,aa),b:put(b,i,bb),out:5+9*physical+out,k};
}
const policies=[{priority:'control',idle:'hold'},{priority:'helper',idle:'drain'},{priority:'random',idle:'random'}];
for(let j=0;j<320;j++){
 const p=j%4===0?Math.floor(random()*4):4+Math.floor(random()*(g.entries.length-4));
 const policy={...policies[j%3],seed:j+7,terminalCount:g.terminalCount};
 if(lower){
  const s=lower.snapshot();assert.ok(s.cursor<0);
  lower=OneBarrelNet.restore(g.wire,{...s,cursor:g.entries[p]},policy);
  assert.ok(equalBits(lower.stages,s.stages));
 }else lower=new OneBarrelNet(g.wire,bits,g.entries[p],policy);
 const e=expected(p),r=executeWord(g,bits,g.entries[p]);
 assert.equal(r.exit,e.out);assert.ok(equalBits(r.bits,g.ready(e.a,e.b)));assert.equal(r.S,e.k);assert.equal(r.L,e.k);
 for(const ev of r.trace)compareCrossing(ev,lower.step());
 assert.ok(equalBits(lower.bits,r.bits));assert.equal(lower.cursor,-2-e.out);
 a=e.a;b=e.b;bits=r.bits;cost+=r.charged;
 const kind=p<4?p:externalOps[(p-4)%9]+4;kinds.set(kind,(kinds.get(kind)??0)+1);
}
assert.equal(kinds.size,13);assert.equal(lower.contacts+lower.debt,cost);
console.log('PASS mixed same-word external and arithmetic calls, all operation kinds, native residual retained',
 {calls:320,kinds:[...kinds],crossings:lower.calls,executed:lower.contacts,owed:lower.debt,required:cost});
