// Replay actual course circuits through the independent S/L and VTech-Net
// engines. Neither the specification nor the observer drives the native run.
import assert from 'node:assert/strict';
import {createHash} from 'node:crypto';
import {readFileSync,writeFileSync} from 'node:fs';
import {fileURLToPath} from 'node:url';
import {initial,expected,fromNative,circuits,ENTER_A,UNUSED} from '../research/vtech/papers/umc-course/primitives/two-bit.mjs';
import {OneBarrelNet,compareCrossing,equalBits,roomStart,roomTick,roomCollect,roomTravel,randomOrder} from '../research/vtech/papers/umc-course/engine/one-barrel-net.mjs';
import {crossSL} from '../research/vtech/papers/umc-course/engine/sl-network.mjs';
import {elaborateRoom,nativeEventPath} from '../research/vtech/papers/umc-course/engine/room-topology.mjs';

const N=Number(process.argv[2]??10000), seed=Number(process.argv[3]??0x625626);
assert(Number.isSafeInteger(N)&&N>0&&N<=10000000);
assert(Number.isInteger(seed)&&seed>=1&&seed<=0xffffffff);
const destination=process.argv[4];
const layout=elaborateRoom();
const sources=['primitives/two-bit.mjs','engine/one-barrel-net.mjs','engine/sl-network.mjs','engine/room-topology.mjs'];
const sha256=p=>createHash('sha256').update(readFileSync(p)).digest('hex');
const hashes=Object.fromEntries(sources.map(p=>[p,sha256(new URL('../research/vtech/papers/umc-course/'+p,import.meta.url))]));
const observe=e=>assert(nativeEventPath(layout,e).length>0);
const idleModes=['hold','drain','random'];

function exhaustiveRoom() {
 let nodes=0,edges=0,terminals=0;
 for(const line of [0,1])for(const bit of [0,1])for(const stage of [0,1,2]){
  // Every possible priority word is represented by this finite state DAG.
  // Include elapsed contacts in the key to avoid hiding a non-progress loop.
  const queue=[[roomStart(line,bit,stage),0]], seen=new Set();
  while(queue.length){
   const [s,n]=queue.pop(),key=JSON.stringify([s,n]);
   if(seen.has(key))continue;
   seen.add(key);nodes++;
   const done=roomCollect(s);
   if(s.control.startsWith('out')){
    assert(done);assert.equal(done.channel,line?2:bit);assert.equal(done.bit,1-bit);
    assert.equal(n+done.stage,(line?12:2)+stage);terminals++;continue;
   }
   assert(n<14,'First-exit progress bound exhausted');
   for(const priority of [false,true]){
    const e=roomTick(s,priority);assert(e,'Unexpected deadlock');observe({...e,before:s});
    queue.push([e.room,n+1]);edges++;
   }
  }
 }
 return {startStates:12,nodes,edges,terminalStates:terminals};
}

function sharedTrial(seed, input, fixed, trace) {
 const rng=randomOrder(seed);let bit=input,stage=0,contacts=0,cost=0;
 const coverage={branch:0,blind:0};
 // Reuse the same retained room, including unfinished helper return.
 // Alternating operations include both entrance modes by construction.
 for(let i=0;i<12;i++){
  const line=i%2, choose=()=>fixed==='control'?false:fixed==='helper'?true:rng()<.5;
  coverage[line?'blind':'branch']++;
  const p=roomTravel(line,bit,stage,choose,e=>{observe(e);trace?.push(e)});
  assert.equal(p.channel,line?2:bit);assert.equal(p.bit,1-bit);
  contacts+=p.n;cost+=line?12:2;bit=p.bit;stage=p.stage;
  assert.equal(contacts+stage,cost);
 }
 assert.equal(bit,input);
 return {calls:12,contacts,debt:stage,coverage};
}

function circuitTrial(name, value, schedule, changeWire, trace) {
 const cfg=initial(name,value);
 if(changeWire)changeWire(cfg.wire);
 const native=new OneBarrelNet(cfg.wire,cfg.initial,cfg.entry,{...schedule,terminalCount:cfg.terminalCount});
 // Independent immutable canonical wiring for ideal execution, even under mutation.
 const canonical=initial(name,value),q=canonical.initial.slice();
 let cursor=canonical.entry;
 for(let i=0;i<(circuits[name].loop?12:1);i++){
  let budget=8;
  do{
   assert(--budget>0,'Crossing timeout');
   const ideal=crossSL(canonical.wire,q,cursor);
   const actual=native.step(e=>{observe(e);trace?.push(e)});
   compareCrossing(ideal,actual);
   cursor=ideal.next;assert(equalBits(q,native.bits));assert.notEqual(cursor,UNUSED);
  }while(cursor>=0&&cursor!==ENTER_A);
  const spec=expected(name,value);
  assert.equal(cursor,spec.exit);assert.equal(fromNative(native.bits),spec.value);
  value=spec.value;
 }
 native.balance();
 return {calls:native.calls,contacts:native.contacts,debt:native.debt};
}

const names=['shared-switch',...Object.keys(circuits)], rows=[];
for(const name of names){
 const random=randomOrder(seed), failures=[], coverage={}, stats={calls:0,contacts:0,debt:0};
 let passed=0; const domain=name==='shared-switch'?2:4;
 const run=(input,s,trace)=>name==='shared-switch'?sharedTrial(s.seed,input,s.priority,trace):circuitTrial(name,input,s,undefined,trace);
 // Deterministic corner cases are separate from randomly generated trials.
 let corner=0;
 for(let v=0;v<domain;v++)for(const priority of ['control','helper'])for(const idle of ['hold','drain','random']){
  run(v,{seed,priority,idle});corner++;
 }
 for(let i=0;i<N;i++){
  const input=Math.floor(random()*domain), s={seed:1+Math.floor(random()*0xfffffffe),priority:'random',idle:idleModes[Math.floor(random()*3)]};
  const key=input+':'+s.idle;coverage[key]=(coverage[key]??0)+1;
  try{
   const result=run(input,s);
   for(const k of Object.keys(stats))stats[k]+=result[k];passed++;
  }catch(error){
   const trace=[];
   try{run(input,s,trace)}catch{}
   failures.push({trial:i,input,schedule:s,error:String(error),trace});
  }
 }
 const row={circuit:name,passed,trials:N,deterministicCorners:corner,coverage,...stats,failures};
 rows.push(row);console.log(name,passed+'/'+N,'corners',corner,'calls',stats.calls,'executed contacts',stats.contacts,'pending contacts',stats.debt);
}
const mutations=[];
for(const [name,input,modify] of [
 ['inc',1,w=>w[0]= -2], // cut carry before high bit
 ['dec',2,w=>w[1]= -2], // cut borrow
 ['decjz',0,w=>w[4]= -3], // skip required low-bit repair
]){
 assert.throws(()=>circuitTrial(name,input,{seed,priority:'control',idle:'hold'},modify),/Crossing disagreement: next/);
 mutations.push({circuit:name,input,detected:true});
}
const report={schema:'umc-reliability/v1',model:'conditional VTech-Net / UMC-IR; no geometry or physical reliability claim',node:process.version,seed,sourceSHA256:hashes,runnerSHA256:sha256(fileURLToPath(import.meta.url)),exhaustiveRoom:exhaustiveRoom(),mutations,rows};
if(destination)writeFileSync(destination,JSON.stringify(report,null,2)+'\n');
console.log(JSON.stringify({exhaustiveRoom:report.exhaustiveRoom,mutations}));
if(rows.some(r=>r.passed!==r.trials))process.exitCode=1;
