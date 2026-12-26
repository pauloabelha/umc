// Replay actual course circuits through the independent S/L and VTech-Net
// engines. Neither the specification nor the observer drives the native run.
import assert from 'node:assert/strict';
import {createHash} from 'node:crypto';
import {readFileSync,writeFileSync} from 'node:fs';
import {fileURLToPath} from 'node:url';
import {initial,expected,fromNative,circuits,ENTER_A,UNUSED} from '../research/vtech/papers/umc-course/primitives/two-bit.mjs';
import {OneBarrelNet,compareCrossing,equalBits,roomStart,roomTick,roomCollect,randomOrder} from '../research/vtech/papers/umc-course/engine/one-barrel-net.mjs';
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

// Closed, immutable one-room wiring. Branch outlets are 0/1; Blind is 2.
// The next entrance is selected by the actual network exit, never an oracle.
const sharedProfiles=Object.freeze({
 'alternate-branch':{wire:[1,1,0],entry:0},
 'alternate-blind':{wire:[1,1,0],entry:1},
 'branch-only':{wire:[0,0,0],entry:0},
 'blind-only':{wire:[1,1,1],entry:1},
});
const profileNames=Object.keys(sharedProfiles);

function sharedTrial(input, schedule, trace) {
 const profile=sharedProfiles[schedule.profile];
 assert(profile,'Unknown shared-switch profile');
 const wire=Object.freeze([...profile.wire]), q=Uint8Array.of(input);
 const native=new OneBarrelNet(wire,q,profile.entry,schedule);
 let cursor=profile.entry,active=0,idle=0,cost=0;
 const coverage={branch:0,blind:0};
 for(let i=0;i<12;i++){
  const line=cursor&1,old=q[0];
  coverage[line?'blind':'branch']++;cost+=line?12:2;
  const ideal=crossSL(wire,q,cursor);
  const actual=native.step(e=>{
   observe(e);trace?.push(e);
   if(e.idle)idle++;else active++;
  });
  compareCrossing(ideal,actual);
  assert.equal(actual.out,line?2:old);
  assert.equal(actual.bit,1-old);
  cursor=ideal.next;
  assert.equal(native.cursor,cursor);assert(equalBits(q,native.bits));
  native.balance();assert.equal(active+idle+native.debt,cost);
 }
 assert.equal(native.calls,12);assert.equal(native.bits[0],input);
 assert.equal(native.activeContacts,active);assert.equal(native.idleContacts,idle);
 assert.equal(native.contacts,active+idle);
 if(schedule.idle==='hold')assert.equal(idle,0);
 return {calls:12,contacts:active+idle,debt:native.debt,active,idle,coverage};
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
 const shared=name==='shared-switch';
 const run=(input,s,trace)=>shared?sharedTrial(input,s,trace):circuitTrial(name,input,s,undefined,trace);
 const idleEvidence={};
 const profiles=shared?profileNames:[undefined];
 // Deterministic corner cases are separate from randomly generated trials.
 let corner=0;
 for(let v=0;v<domain;v++)for(const priority of ['control','helper'])for(const idle of ['hold','drain','random'])for(const profile of profiles){
  run(v,{seed,priority,idle,...(shared?{profile}:{})});corner++;
 }
 for(let i=0;i<N;i++){
  const input=Math.floor(random()*domain), s={seed:1+Math.floor(random()*0xfffffffe),priority:'random',idle:idleModes[Math.floor(random()*3)]};
  if(shared)s.profile=profileNames[Math.floor(random()*profileNames.length)];
  const key=[input,s.idle,...(shared?[s.profile]:[])].join(':');coverage[key]=(coverage[key]??0)+1;
  try{
   const result=run(input,s);
   for(const k of Object.keys(stats))stats[k]+=result[k];passed++;
   if(shared){
    const e=idleEvidence[key]??={trials:0,activeContacts:0,idleContacts:0,positiveIdleTrials:0};
    e.trials++;e.activeContacts+=result.active;e.idleContacts+=result.idle;
    if(result.idle>0)e.positiveIdleTrials++;
   }
  }catch(error){
   const trace=[];
   try{run(input,s,trace)}catch{}
   failures.push({trial:i,input,schedule:s,error:String(error),trace});
  }
 }
 const row={circuit:name,passed,trials:N,deterministicCorners:corner,coverage,...stats,failures,...(shared?{idleEvidence}:{})};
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
// Discriminator for the original harness defect: a known retained-helper
// workload must actually execute between-call return contacts in non-hold modes.
const idlePolicyControl=idleModes.map(idle=>{
 const schedule={seed:7,priority:'control',idle,profile:'alternate-branch'};
 const r=sharedTrial(0,schedule);
 assert.equal(r.idle,{hold:0,drain:10,random:8}[idle]);
 assert.equal(r.active+r.idle+r.debt,84);
 return {idle,activeContacts:r.active,idleContacts:r.idle,debt:r.debt};
});
const report={schema:'umc-reliability/v2',idlePolicyControl,model:'conditional VTech-Net / UMC-IR; no geometry or physical reliability claim',node:process.version,seed,sourceSHA256:hashes,runnerSHA256:sha256(fileURLToPath(import.meta.url)),exhaustiveRoom:exhaustiveRoom(),mutations,rows};
if(destination)writeFileSync(destination,JSON.stringify(report,null,2)+'\n');
console.log(JSON.stringify({exhaustiveRoom:report.exhaustiveRoom,mutations}));
if(rows.some(r=>r.passed!==r.trials))process.exitCode=1;
