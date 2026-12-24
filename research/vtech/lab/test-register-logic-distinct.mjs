import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {execFileSync} from 'node:child_process';
import {fileURLToPath} from 'node:url';
import {buildDistinctLogic,executeDistinctLogic,OPS,OUT} from './register-logic-distinct.mjs';
import {OneBarrelNet,compareCrossing,equalBits,randomOrder} from './one-barrel-net.mjs';
const regPath=process.argv[2]??fileURLToPath(new URL('./register-cell.json',import.meta.url));
const leanPath=process.argv[3]??new URL('../../../prior-art/RegisterLogicDistinctData.lean',import.meta.url);
const reg=JSON.parse(readFileSync(regPath,'utf8')),g=buildDistinctLogic(reg);
assert.equal(execFileSync(process.execPath,[fileURLToPath(new URL('./emit-register-logic-distinct.mjs',import.meta.url)),regPath],{encoding:'utf8'}),readFileSync(leanPath,'utf8'));
assert.equal(g.sites,216);assert.equal(g.entries.length,13);
for(let bank=0;bank<2;bank++)for(let s=0;s<16;s++)for(let p=0;p<3;p++){
 const d=reg.routes[s][p],expected=d<32?bank*32+d:g.continuation[bank][d-32];
 assert.equal(g.routes[bank*16+s][p],expected,'Internal RegCell wire must be exact');
}
function spec(a,b,op){
 const n=a+b,minus=b-a;
 switch(op){
  case 'AR':return [a,b,a];
  case 'AW0':return [0,b,2];
  case 'AW1':return [1,b,3];
  case 'BR':return [a,b,4+b];
  case 'BW0':return [a,0,6];
  case 'BW1':return [a,1,7];
  case 'ADD0':return [a,n%2,8+(n>>1)];
  case 'ADD1':return [a,(n+1)%2,8+((n+1)>>1)];
  case 'AND':return [a,Number(Boolean(a&&b)),10];
  case 'OR':return [a,Number(Boolean(a||b)),11];
  case 'XOR':return [a,Number(a!==b),12];
  case 'SUB0':return [a,(minus+2)%2,13+Number(minus<0)];
  case 'SUB1':return [a,(minus+1)%2,13+Number(minus-1<0)];
 }
}
function perKind(a,b,op){
 switch(op){
  case 'AR':case 'BR':return 18;
  case 'AW0':return a?9:4;
  case 'AW1':return a?4:9;
  case 'BW0':return b?13:8;
  case 'BW1':return b?8:13;
  case 'ADD0':return a?69:24;
  case 'ADD1':return a?30:75;
  case 'AND':return a?36:b?53:48;
  case 'OR':return a?(b?54:59):42;
  case 'XOR':return a?103:48;
  case 'SUB0':return a?119:54;
  case 'SUB1':return a?60:125;
 }
}
function check(bits,a,b,j,graph=g){
 const r=executeDistinctLogic(graph,bits,j),[na,nb,out]=spec(a,b,OPS[j]);
 assert.equal(r.exit,out);assert.ok(equalBits(r.bits,graph.ready(na,nb)),'Whole ready state differs');
 const c=perKind(a,b,OPS[j]);assert.equal(r.S,c);assert.equal(r.L,c);assert.equal(r.charged,14*c);
 return {...r,na,nb};
}
let cases=0,crossings=0,nativeCases=0,nativeCalls=0,contacts=0,debt=0,required=0;
const policies=[{seed:17,priority:'control',idle:'hold'},{seed:19,priority:'helper',idle:'drain'},{seed:23,priority:'random',idle:'random'}];
const opts=x=>({...x,terminalCount:16});
for(const a of [0,1])for(const b of [0,1])for(let j=0;j<OPS.length;j++){
 const initial=g.ready(a,b),r=check(initial.slice(),a,b,j);cases++;crossings+=r.visits;
 for(const policy of policies){
  const net=new OneBarrelNet(g.wire,initial,g.entries[j],opts(policy));
  for(const event of r.trace)compareCrossing(event,net.step());
  assert.equal(net.cursor,-2-r.exit);assert.ok(equalBits(net.bits,r.bits));
  assert.equal(net.contacts+net.debt,r.charged);
  nativeCases++;nativeCalls+=net.calls;contacts+=net.contacts;debt+=net.debt;required+=r.charged;
 }
}
const rng=randomOrder(111);
let a=0,b=0,bits=g.ready(a,b),lower=null,mixed=0,cost=0;
for(let i=0;i<256;i++){
 const j=Math.floor(rng()*OPS.length),policy=policies[i%3];
 const initial=bits.slice();
 // Explicit external selection *only* at previous exit. All native
 // helper stages and all twelve data-pair sites travel into the next call.
 if(lower){
  assert.ok(lower.cursor<0);
  const previous=lower.snapshot();
  lower=OneBarrelNet.restore(g.wire,{...previous,cursor:g.entries[j]},opts(policy));
  assert.ok(equalBits(lower.stages,previous.stages));
  assert.ok(equalBits(lower.bits,initial));
 }else lower=new OneBarrelNet(g.wire,initial,g.entries[j],opts(policy));
 const owed=lower.debt,start=lower.contacts,r=check(bits,a,b,j);
 for(const e of r.trace)compareCrossing(e,lower.step());
 assert.equal(lower.cursor,-2-r.exit);assert.ok(equalBits(lower.bits,r.bits));
 assert.equal(lower.contacts-start+lower.debt,r.charged+owed);
 a=r.na;b=r.nb;bits=r.bits;mixed++;cost+=r.charged;
}
assert.equal(lower.contacts+lower.debt,cost);
console.log('PASS 52 ideal cases and three native schedules per case; 256 mixed reuses with actual retained states',
 {cases,crossings,nativeCases,nativeCalls,contacts,debt,required,mixed,mixedCrossings:lower.calls,mixedActual:lower.contacts,mixedDebt:lower.debt,mixedRequired:cost});
// Deliberately misdirect a real subtract borrow exit.
{
 const j=OPS.indexOf('SUB0'),out=check(g.ready(1,0),1,0,j),bad=g.wire.slice(),last=out.trace.at(-1);
 bad[last.site*3+last.out]=-2-OUT.SUB0;
 assert.throws(()=>check(g.ready(1,0),1,0,j,{...g,wire:bad}),/Expected values/);
}
// Native terminals are part of the graph domain, never repaired.
{
 const a=Uint8Array.of(0),w=Int32Array.of(-17,-2,-3);
 assert.throws(()=>new OneBarrelNet(w,a,0),/invalid terminal/);
 const net=new OneBarrelNet(w,a,0,{terminalCount:16});
 assert.equal(net.step().next,-17);
 const corrupt=Int32Array.of(-18,-2,-3);
 assert.throws(()=>new OneBarrelNet(corrupt,a,0,{terminalCount:16}),/invalid terminal/);
 assert.throws(()=>new OneBarrelNet(w,a,0,{terminalCount:0}),/Invalid terminal count/);
 assert.throws(()=>new OneBarrelNet(w,a,0,{terminalCount:3.5}),/Invalid terminal count/);
 assert.throws(()=>OneBarrelNet.restore(w,net.snapshot()),/terminal count mismatch/);
 assert.throws(()=>OneBarrelNet.restore(w,{...net.snapshot(),cursor:-18},{terminalCount:16}),/token address invalid/);
}
console.log('PASS broken borrow wire, native terminal-range/domain/restore negative tests');
