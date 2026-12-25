import assert from 'node:assert/strict';
import {readFileSync,writeFileSync,mkdirSync} from 'node:fs';
import {makeMarbly8,loadProgram,inspect,instruction,FIBONACCI,romWord,OPCODES,assembleMarbly8} from './marbly8.mjs';
import {appendMarbly8RAM} from './append-ram.mjs';
import {crossSL} from './sl-network.mjs';
import {roomTravel,parked,roomTick,roomCollect,randomOrder,compareCrossing,equalBits} from './one-barrel-net.mjs';
const reg=JSON.parse(readFileSync(new URL('./register-cell.json',import.meta.url),'utf8'));
const cpu=makeMarbly8(reg,{appendRAM:appendMarbly8RAM}),ready=(b)=>b?reg.ready1:reg.ready0;
const bitsOf=(n,i)=>(n>>i)&1;
const program=assembleMarbly8(readFileSync(new URL('./programs/fibonacci.marbly',import.meta.url),'utf8'));
assert.deepEqual(program,[...FIBONACCI.slice(0,-1),romWord('STORE',13),romWord('LDIB',0),romWord('LOAD',13),romWord('HALT')]);
const ref=(program,state)=>{
 const {op,arg}=program[state.pc]??romWord('HALT'),s={...state,mem:state.mem.slice(),pc:state.pc===15?null:state.pc+1,halt:false,fault:state.pc===15};
 switch(OPCODES[op]){
  case 'HALT':s.pc=null;s.halt=true;s.fault=false;break;
  case 'JMP':s.pc=arg%cpu.slots;s.fault=false;break;
  case 'MOVCB':s.C=state.B;break;
  case 'ADD':s.B=(state.A+state.B)&255;break;
  case 'MOVAC':s.A=state.C;break;
  case 'DECD':s.D=(state.D-1)&255;break;
  case 'JNZD':if(state.D!==0){s.pc=arg%cpu.slots;s.fault=false;}break;
  case 'LDID':s.D=arg;break;
  case 'LDIB':s.B=arg;break;
  case 'LDIA':s.A=arg;break;
  case 'LOAD':s.addr=arg%16;s.B=state.mem[s.addr];break;
  case 'STORE':s.addr=arg%16;s.mem[s.addr]=state.B;break;
  case 'MOVBC':s.B=state.C;break;
  case 'MOVCA':s.C=state.A;break;
  case 'SUB':s.B=(state.B-state.A)&255;break;
  case 'MOVDB':s.D=state.B;break;
  default:throw Error('invalid opcode');
 }
 return s;
};
const canonical=(baseline,s)=>{
 const bits=baseline.slice();
 for(const r of ['A','B','C','D'])for(let i=0;i<8;i++)bits.set(ready(bitsOf(s[r],i)),cpu.regBases[r][i]);
 cpu.ram.memoryBitSites.forEach((word,a)=>word.forEach((base,i)=>bits.set(ready(bitsOf(s.mem[a],i)),base)));
 cpu.ram.addressBitSites.forEach((base,r)=>bits.set(ready(bitsOf(s.addr,3-Math.floor(Math.log2((r%15)+1)))),base));
 return bits;
};
function start(program,init={}){
 const baseline=loadProgram(cpu,program),state={pc:0,halt:false,A:0,B:0,C:0,D:0,mem:Array(16).fill(0),addr:0,...init};
 return {baseline,state,bits:canonical(baseline,state),cursor:cpu.entries[state.pc]};
}
let checked=0,visits=0;
function checkOne(program,m,trace=false){
 const expected=ref(program,m.state),old=m.bits.slice(),cursor=m.cursor;
 const rec=instruction(cpu,m.bits,cursor,{trace});
 m.cursor=rec.cursor;m.state=expected;
 const obs=inspect(cpu,m.bits,m.cursor);
 assert.ok(equalBits(m.bits,canonical(m.baseline,expected)),'noncanonical final complete retained state');
 for(const r of ['A','B','C','D','pc','halt'])assert.equal(obs[r],expected[r]);
 assert.equal(obs.fault,expected.fault);assert.equal(rec.S,rec.L);
 checked++;visits+=rec.visits;
 return {start:cursor,initial:Array.from(old),events:rec.events.map(e=>({site:e.site,inlet:e.entrance==='L'?1:0,old:e.old,outlet:e.out,new:e.bit,next:e.next})),finish:m.cursor,expected:Array.from(m.bits)};
}
// Same exact wire table for each independently loaded ROM image. Test
// every opcode at every nonterminal slot, with boundary-value and random
// state/operand/carry cases. All auxiliary and ROM state checked.
const rng=randomOrder(49718);
for(let pc=0;pc<15;pc++)for(let op=0;op<16;op++)for(let k=0;k<12;k++){
 const arg=k<4?[0,1,15,255][k]:Math.floor(rng()*256),
   pg=Array.from({length:16},()=>romWord('HALT'));pg[pc]=romWord(op,arg);
 const B=k===0?0:k===1?255:Math.floor(rng()*256),A=k===0?255:k===1?1:Math.floor(rng()*256);
 const m=start(pg,{pc,A,B,C:Math.floor(rng()*256),D:k===0?0:k===1?1:Math.floor(rng()*256),
   mem:Array.from({length:16},()=>Math.floor(rng()*256)),addr:Math.floor(rng()*16)});
 checkOne(pg,m);
}
console.log('PASS',checked,'opcode × PC × edge/random states, same graph, full canonical retained image');
// The last slot may halt or explicitly jump; ordinary fallthrough is
// a distinct capacity FAULT and never a successful Lean checkpoint.
let capacities=0;
for(let op=0;op<16;op++)for(const D of [0,128]){
 const pg=Array.from({length:16},()=>romWord('HALT'));pg[15]=romWord(op,5);
 const m=start(pg,{pc:15,A:3,B:7,C:9,D,mem:Array.from({length:16},(_,i)=>i)});
 checkOne(pg,m);if(m.state.fault)capacities++;
}
assert.equal(capacities,27); // HALT/JMP both nonfault, JNZD taken nonfault.
for(const bad of [NaN,1.5,-1,16,undefined]){
 if(bad!==undefined)assert.throws(()=>romWord(bad,0));
}
for(const bad of [NaN,1.5,-1,256])assert.throws(()=>romWord('HALT',bad));
for(const bad of [{op:0},{op:16,arg:0},{op:0,arg:1.5},{op:NaN,arg:0}])assert.throws(()=>loadProgram(cpu,[bad]));
assert.throws(()=>loadProgram(cpu,[romWord('HALT')],{A:-1,B:0,C:0,D:0}));
console.log('PASS 32 final-slot cases,',capacities,'explicit capacity FAULT; malformed ROM/register input rejected');
const m=start(program),receipts=[],states=[m.state];let count=0;
while(m.cursor>=0){receipts.push(checkOne(program,m,true));states.push(m.state);assert.ok(++count<100);}
assert.equal(m.state.B,89);assert.equal(m.state.mem[13],89);assert.equal(m.state.D,0);assert.equal(m.state.A,55);
assert.equal(m.state.halt,true);
console.log('PASS Fibonacci + STORE/clear/LOAD, 57 instructions, 133420 visits');
const dest=process.argv[2];
if(dest){
 mkdirSync(dest,{recursive:true});
 writeFileSync(dest+'/circuit.json',JSON.stringify({siteCount:cpu.sites,exitCount:2,wire:Array.from(cpu.wire),entries:cpu.entries}));
 writeFileSync(dest+'/layout.json',JSON.stringify({regBases:cpu.regBases,rom:cpu.rom,ramBase:cpu.ram.base,addressBitSites:cpu.ram.addressBitSites,memoryBitSites:cpu.ram.memoryBitSites,template:Array.from(cpu.initial)}));
 writeFileSync(dest+'/receipts.json',JSON.stringify(receipts));
 for(const i of [0,4,7,52,53,55,56])writeFileSync(dest+'/receipt'+i+'.json',JSON.stringify(receipts[i]));
 writeFileSync(dest+'/states.json',JSON.stringify(states));
 writeFileSync(dest+'/ram-projection.json',JSON.stringify({ramPortProjection:cpu.ram.portProjection,ramExitProjection:cpu.ram.exitProjection,rawLoadEntry:cpu.ram.loadEntry,rawStoreEntry:cpu.ram.rawStoreEntry,setEntries:cpu.ram.setEntries}));
}
// Full actual native room scheduler, persistent helper phases across
// instructions. Avoid O(siteCount) scans per event: pending set.
let nativeVisits=0,nativeContacts=0,nativeCharged=0,sd=0,ed=0;
for(let seed=1;seed<=10;seed++){
 const m=start(program),ideal=m.bits.slice(),stage=new Uint8Array(cpu.sites),pending=new Set(),rand=randomOrder(seed);
 let debt=0,contacts=0,charged=0,cv=0,c=m.cursor,q=c;
 const setStage=(i,v)=>{debt+=v-stage[i];stage[i]=v;if(v)pending.add(i);else pending.delete(i);};
 if(seed%2)for(let i=0;i<cpu.sites;i++)setStage(i,i%3);
 const initialDebt=debt;
 const idleMode=['hold','drain','random'][seed%3],priority=['control','helper','random'][Math.floor(seed/3)%3];
 const idle=()=>{
  let n=idleMode==='hold'?0:idleMode==='drain'?Math.min(debt,4):Math.floor(rand()*3);
  while(n--&&pending.size){const i=pending.values().next().value;
   const p=roomCollect(roomTick(parked(m.bits[i],stage[i]),true).room);
   assert.equal(p.bit,m.bits[i]);assert.equal(p.stage,stage[i]-1);setStage(i,p.stage);contacts++;}
 };
 let n=0;
 while(c>=0){
  do {
   const e=crossSL(cpu.wire,ideal,q);q=e.next;idle();
   const i=c>>1,line=c&1,old=m.bits[i];
   const p=roomTravel(line,old,stage[i],()=>priority==='helper'||(priority==='random'&&rand()<.5));
   const next=cpu.wire[3*i+p.channel];
   compareCrossing(e,{site:i,entrance:line?'L':'S',old,out:p.channel,next,bit:p.bit});
   m.bits[i]=p.bit;setStage(i,p.stage);contacts+=p.n;charged+=line?12:2;c=next;cv++;
  }while(c>=0&&!cpu.entries.includes(c));
  m.state=ref(program,m.state);assert.ok(equalBits(m.bits,canonical(m.baseline,m.state)));
  assert.ok(equalBits(m.bits,ideal));assert.equal(q,c);
  assert.equal(c,m.state.halt?-2:cpu.entries[m.state.pc]);
  assert.ok(++n<100);
 }
 assert.equal(n,57);assert.equal(cv,133420);assert.equal(contacts+debt,charged+initialDebt);
 nativeVisits+=cv;nativeContacts+=contacts;nativeCharged+=charged;sd+=initialDebt;ed+=debt;
 console.log('PASS actual native schedule',seed,'57 checkpoints',cv,'visits');
}
// Independent UMC-Zoom spot checks across all 16 opcodes on randomized
// full RAM/register state, arbitrary initial legal helper residue and
// arbitrary ROM slot. Native local travel only, no macro engine steering.
let zoomVisits=0;
for(let seed=1;seed<=32;seed++){
 const rand=randomOrder(17911+seed),pc=Math.floor(rand()*15),
   pg=Array.from({length:16},()=>romWord('HALT'));pg[pc]=romWord((seed-1)%16,Math.floor(rand()*256));
 const m=start(pg,{pc,A:Math.floor(rand()*256),B:Math.floor(rand()*256),C:Math.floor(rand()*256),D:Math.floor(rand()*256),
   mem:Array.from({length:16},()=>Math.floor(rand()*256)),addr:Math.floor(rand()*16)});
 const expected=ref(pg,m.state),ideal=m.bits.slice(),st=new Uint8Array(cpu.sites);
 for(let i=0;i<128;i++)st[Math.floor(rand()*cpu.sites)]=Math.floor(rand()*3);
 let debt=st.reduce((x,y)=>x+y,0),initialDebt=debt,c=m.cursor,q=c,raw=0,charge=0,vis=0;
 do{
  assert.ok(++vis<100000);
  const e=crossSL(cpu.wire,ideal,q);q=e.next;
  // Random independent idle helper events can occur before each contact.
  const idle=Math.floor(rand()*cpu.sites);
  if(st[idle]&&rand()<.5){
   const t=roomCollect(roomTick(parked(m.bits[idle],st[idle]),true).room);
   assert.equal(t.bit,m.bits[idle]);assert.equal(t.stage,st[idle]-1);
   st[idle]=t.stage;debt--;raw++;
  }
  const i=c>>1,line=c&1,old=m.bits[i],ph=st[i],p=roomTravel(line,old,ph,()=>rand()<.5),next=cpu.wire[3*i+p.channel];
  compareCrossing(e,{site:i,entrance:line?'L':'S',old,out:p.channel,next,bit:p.bit});
  m.bits[i]=p.bit;st[i]=p.stage;debt+=p.stage-ph;raw+=p.n;charge+=line?12:2;c=next;
 }while(c>=0&&!cpu.entries.includes(c));
 assert.equal(c,expected.halt?-2:cpu.entries[expected.pc]);assert.equal(q,c);
 assert.ok(equalBits(ideal,m.bits));assert.ok(equalBits(m.bits,canonical(m.baseline,expected)));
 assert.equal(raw+debt,charge+initialDebt);zoomVisits+=vis;
}
console.log('PASS 32 randomized native instruction microscope checks across all ISA operations:',zoomVisits,'actual leaf visits');
// Deliberate severed initial instruction entry must fail.
const bad=start(program),i=bad.cursor>>1,j=3*i+2,old=cpu.wire[j];cpu.wire[j]=-3;
assert.throws(()=>checkOne(program,bad),assert.AssertionError);cpu.wire[j]=old;
assert.equal(nativeContacts+ed,nativeCharged+sd);
console.log(JSON.stringify({sites:cpu.sites,checked,visits,nativeVisits,nativeContacts,nativeCharged,sd,ed,zoomVisits,scope:'conditional VTech-Net, not stock geometry'}));
