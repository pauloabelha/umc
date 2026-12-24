import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {execFileSync} from 'node:child_process';
import {fileURLToPath} from 'node:url';
import {rippleBlueprint,encodeOperands,readOperands,traverse,carryExit} from './ripple-alu.mjs';
import {OneBarrelNet,compareCrossing,equalBits,randomOrder} from './one-barrel-net.mjs';
const b=(v,i)=>Math.floor(v/2**i)%2;
// Pure observer/spec, never called by the primitive traversal.
function expectedCost(w,a,v,c){
 let n=0;for(let i=0;i<w;i++){let x=b(a,i),y=b(v,i);n+=36+12*c+2*Number(x!==c);c=Math.floor((x+y+c)/2);}return n;
}
function checkedCall(p,s,a,v,c){
 const result=traverse(p,s,p.entries[c]),sum=a+v+c,answer=sum%2**p.width,co=Math.floor(sum/2**p.width);
 assert.equal(result.carry,co);assert.deepEqual(readOperands(p,result.bits),{a,b:answer});
 assert.ok(equalBits(result.bits,encodeOperands(p,a,answer)),'All auxiliary states must be restored');
 const n=expectedCost(p.width,a,v,c);
 assert.equal(result.crossings,n);
 assert.equal(result.trace.filter(e=>e.entrance==='S').length,n/2);
 assert.equal(result.trace.filter(e=>e.entrance==='L').length,n/2);
 return result;
}
assert.equal(execFileSync(process.execPath,[fileURLToPath(new URL('./emit-ripple-bit-lean.mjs',import.meta.url))],{encoding:'utf8'}),readFileSync(process.argv[2]??new URL('../../../prior-art/RippleBitBlueprint.lean',import.meta.url),'utf8'),'Lean blueprint must match actual generator exactly');
let cases=0,visits=0;
for(let w=1;w<=6;w++){
 const p=rippleBlueprint(w),m=2**w;assert.equal(p.initial.length,w*34);
 for(let a=0;a<m;a++)for(let v=0;v<m;v++)for(let c=0;c<2;c++){
  const r=checkedCall(p,encodeOperands(p,a,v),a,v,c);cases++;visits+=r.crossings;
 }
 console.log('PASS exhaustive width',w,'sites',p.initial.length,'cases',m*m*2);
}
// Real circuit reused at its exposed input, no internal data reinitialization.
{
 const p=rippleBlueprint(8),rng=randomOrder(19),m=2**p.width;
 for(let j=0;j<250;j++){
  let a=Math.floor(rng()*m),v=Math.floor(rng()*m),s=encodeOperands(p,a,v);
  for(let repeat=0;repeat<8;repeat++){
   let c=Math.floor(rng()*2),r=checkedCall(p,s,a,v,c);s=r.bits;v=(a+v+c)%m;cases++;visits+=r.crossings;
  }
 }
}
// Conditional VTech-Net simulation starts from the same boundary,
// traverses independently, and is compared after each observed crossing.
let lowerCalls=0,contacts=0,owed=0,completedCost=0,lowerCases=0;
for(const w of [1,4,8]){
 const p=rippleBlueprint(w),m=2**w,rng=randomOrder(42);
 const inputs=w===1?Array.from({length:8},(_,v)=>[v>>2,(v>>1)&1,v&1]):Array.from({length:60},()=>[Math.floor(rng()*m),Math.floor(rng()*m),Math.floor(rng()*2)]);
 for(const [a,v,c] of inputs){
  const initial=encodeOperands(p,a,v),r=checkedCall(p,initial.slice(),a,v,c);
  for(const policy of [{seed:2,priority:'control',idle:'hold'},{seed:4,priority:'helper',idle:'drain'},{seed:77,priority:'random',idle:'random'}]){
   const lower=new OneBarrelNet(p.wire,initial,p.entries[c],{...policy,terminalCount:3});
   for(const e of r.trace)compareCrossing(e,lower.step());
   assert.equal(lower.cursor,r.cursor);assert.ok(equalBits(lower.bits,r.bits));
   assert.equal(lower.contacts+lower.debt,7*r.crossings);lower.balance();
   lowerCalls+=lower.calls;contacts+=lower.contacts;owed+=lower.debt;completedCost+=7*r.crossings;lowerCases++;
  }
 }
}
// Negative: break first digit's actual outgoing carry wire in width=2.
// 01+01 ->10 necessarily sends carry=1 to digit1. Route to carry-0 exit
// instead: execution stops early and retained result cannot satisfy spec.
{
 const p=rippleBlueprint(2),lo=p.cells[0],high=p.cells[1];
 const broken=p.wire.slice();let rewired=0;
 for(let site=lo.begin;site<lo.end;site++)for(let out=0;out<3;out++)if(broken[3*site+out]===high.inputs[1]){broken[3*site+out]=carryExit(0);rewired++;}
 assert.ok(rewired>0);
 const mutant={...p,wire:broken},initial=encodeOperands(p,1,1),r=traverse(mutant,initial,mutant.entries[0]);
 assert.notEqual(readOperands(mutant,r.bits).b,2);
 assert.throws(()=>checkedCall(mutant,encodeOperands(p,1,1),1,1,0),/Expected values/);
}
console.log(JSON.stringify({cases,visits,lowerCases,lowerCalls,contacts,owed,completedCost}));
