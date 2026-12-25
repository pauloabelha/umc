// Deliberately narrow validated-receipt accelerator. This is not a general
// CPU macro engine. Immutable graph+ROM+literal chain provenance pinned by
// receipt-manifest.json AFTER the Lean CheckMarbly8 named-chain pass.
import assert from 'node:assert/strict';
import {createHash} from 'node:crypto';
import {readFileSync} from 'node:fs';
import {join} from 'node:path';
import {crossSL} from './sl-network.mjs';
import {roomTravel,parked,roomTick,roomCollect,randomOrder,compareCrossing,equalBits} from './one-barrel-net.mjs';
const sha=v=>createHash('sha256').update(v).digest('hex');
const copyState=s=>({cursor:s.cursor,bits:s.bits.slice(),stages:s.stages.slice(),debt:s.debt});
const equalState=(a,b)=>a.cursor===b.cursor&&a.debt===b.debt&&equalBits(a.bits,b.bits)&&equalBits(a.stages,b.stages);
const stateKey=(id,s)=>sha(Buffer.concat([Buffer.from(id+':'+s.cursor+':'+s.debt+':'),Buffer.from(s.bits),Buffer.from(s.stages)]));
const readPinned=(directory,filename,manifest)=>{
 const bytes=readFileSync(join(directory,filename));
 if(sha(bytes)!==manifest[filename])throw Error('Unvalidated artifact: '+filename);
 return JSON.parse(bytes);
};
/** Explicit native traversal. No host data operation during trace. The
 * deterministic cached schedule is control priority + no unrelated idle
 * returns; Zoom optionally samples other local and idle helper schedules.
 * Actual residual helper stages are retained in the returned state. */
function nativeSegment(graph,record,state,seed=null){
 const next=copyState(state),ideal=state.bits.slice(),wire=graph.wire;
 const rand=seed===null?null:randomOrder(seed);let q=state.cursor,c=q,raw=0,charge=0,ss=0,ls=0;
 assert.equal(c,record.start);assert.ok(equalBits(next.bits,Uint8Array.from(record.initial)));
 const initialDebt=next.debt;
 for(let k=0;k<record.events.length;k++){
  const expected=record.events[k];assert.ok(c>=0);
  const e=crossSL(wire,ideal,q);q=e.next;
  assert.deepEqual({site:e.site,inlet:e.entrance==='L'?1:0,old:e.old,outlet:e.out,new:e.bit,next:e.next},expected);
  if(rand){
   // Potential independent idle return in a room not necessarily visited.
   for(let j=0;j<2;j++){const site=Math.floor(rand()*graph.siteCount),phase=next.stages[site];
    if(phase&&rand()<.5){const p=roomCollect(roomTick(parked(next.bits[site],phase),true).room);
     assert.equal(p.bit,next.bits[site]);assert.equal(p.stage,phase-1);next.stages[site]=p.stage;next.debt--;raw++;
    }}
  }
  const site=c>>1,line=c&1,old=next.bits[site],phase=next.stages[site];
  const travel=roomTravel(line,old,phase,()=>rand?rand()<.5:false),dest=wire[3*site+travel.channel];
  compareCrossing(e,{site,entrance:line?'L':'S',old,out:travel.channel,next:dest,bit:travel.bit});
  next.bits[site]=travel.bit;next.stages[site]=travel.stage;next.debt+=travel.stage-phase;
  raw+=travel.n;charge+=line?12:2;line?ls++:ss++;c=dest;
  if(k+1<record.events.length)assert.ok(c>=0&&!graph.entries.includes(c),'premature checkpoint');
 }
 assert.equal(c,q);assert.equal(c,record.finish);assert.ok(equalBits(ideal,next.bits));
 assert.ok(equalBits(next.bits,Uint8Array.from(record.expected)));
 assert.equal(raw+next.debt,charge+initialDebt);next.cursor=c;
 return {state:next,raw,charge,ss,ls,visits:ss+ls};
}
export class ValidatedFibonacciFast {
 #graph; #receipts; #identity; #cache=new Map(); #snapshots=[]; #state; #index=0; #meter={visits:0,ss:0,ls:0,raw:0,charge:0};
 constructor(directory){
  // The manifest is a shipped trusted release artifact, not provided by
  // a user to authorize arbitrary semantics. Its hashes are tied to the
  // actual named Lean validation log and reproducible source revision.
  const manifest=JSON.parse(readFileSync(new URL('./receipt-manifest.json',import.meta.url),'utf8'));
  this.#graph=readPinned(directory,'circuit.json',manifest);
  readPinned(directory,'layout.json',manifest);readPinned(directory,'ram-projection.json',manifest);
  this.#receipts=readPinned(directory,'receipts.json',manifest);
  this.#identity=sha(JSON.stringify(manifest));assert.equal(this.#receipts.length,57);
  let s={cursor:this.#receipts[0].start,bits:Uint8Array.from(this.#receipts[0].initial),stages:new Uint8Array(this.#graph.siteCount),debt:0};
  this.#state=copyState(s);
  for(let i=0;i<this.#receipts.length;i++){
   const source=copyState(s);this.#snapshots.push(source);
   const result=nativeSegment(this.#graph,this.#receipts[i],source);s=result.state;
   const key=stateKey(this.#identity,source);if(this.#cache.has(key))throw Error('Duplicate checkpoint key');
   this.#cache.set(key,{source,result,index:i});
  }
  this.#snapshots.push(copyState(s));assert.equal(s.cursor,-2);
 }
 snapshot(){return copyState(this.#state);}
 snapshotAt(i){if(i<0||i>=this.#snapshots.length)throw Error('Unknown checkpoint');return copyState(this.#snapshots[i]);}
 get index(){return this.#index;}
 get meter(){return {...this.#meter,debt:this.#state.debt};}
 /** Use only a fully matched cached state, including actual helper residue. */
 lookup(s){
  const hit=this.#cache.get(stateKey(this.#identity,s));
  if(!hit||!equalState(hit.source,s))throw Error('Unknown or changed checkpoint; use literal validation');
  return {...hit.result,state:copyState(hit.result.state)};
 }
 step(){
  const result=this.lookup(this.#state);this.#state=result.state;this.#index++;
  for(const k of ['visits','ss','ls','raw','charge'])this.#meter[k]+=result[k];
  return this.snapshot();
 }
 /** Read-only Zoom snapshot, never replaces the selected cached trajectory.
  * Same schedule returns exact native state; alternative schedules may
  * legitimately have different pending helper debt, same projected bits. */
 zoom(i,seed=null){
  if(i<0||i>=this.#receipts.length)throw Error('Unknown receipt');
  const actual=nativeSegment(this.#graph,this.#receipts[i],this.snapshotAt(i),seed);
  const expected=this.snapshotAt(i+1);
  assert.ok(equalBits(actual.state.bits,expected.bits));assert.equal(actual.state.cursor,expected.cursor);
  if(seed===null)assert.ok(equalState(actual.state,expected));
  return actual;
 }
}
