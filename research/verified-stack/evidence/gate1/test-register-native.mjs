// Execute the Lean-exported static wires through actual S/L crossings
// and the existing native OneBarrel room transition model. No oracle
// participates in routing; spec values are checked only after completion.
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {pathToFileURL} from 'node:url';
import {join,resolve} from 'node:path';
const lab=resolve(process.argv[2]), f=JSON.parse(readFileSync(process.argv[3],'utf8'));
const {Builder,crossSL}=await import(pathToFileURL(join(lab,'sl-network.mjs')));
const {roomTravel,parked,roomTick,roomCollect,randomOrder,compareCrossing,equalBits}
 =await import(pathToFileURL(join(lab,'one-barrel-net.mjs')));
assert.equal(f.routes.length,16);assert.equal(f.entries.length,3);
const {routes,entries,ready0,ready1}=f;
const ready=b=>b?ready1:ready0;
// Independently rebuild the very same primitive wiring with the
// existing pair/duplicate construction, compare every wire to Lean.
const g=new Builder(),r=g.reader('R',2),w0=g.reader('W0',0),w1=g.reader('W1',0);
[0,1].forEach(v=>{g.connect(r.read.outputs[v],r.restore[v].input);g.link(r.restore[v],32+v);});
g.connect(w0.read.outputs[0],w0.restore[0].input);g.link(w0.restore[0],34);
g.connect(w0.read.outputs[1],r.writes[0].input);g.link(r.writes[0],w1.restore[0].input);g.link(w1.restore[0],34);
g.connect(w1.read.outputs[1],w1.restore[1].input);g.link(w1.restore[1],35);
g.connect(w1.read.outputs[0],r.writes[1].input);g.link(r.writes[1],w0.restore[1].input);g.link(w0.restore[1],35);
assert.deepEqual(g.wires,routes);assert.deepEqual(g.bits,ready0);assert.deepEqual([r.read.input,w0.read.input,w1.read.input],entries);

function bankWire(w){
 const a=[];for(let k=0;k<w;k++)for(const row of routes)for(const dst of row)
 a.push(dst<32?32*k+dst:-2-(4*k+dst-32));
 return Int32Array.from(a);
}
function encode(bits){return Uint8Array.from(bits.flatMap(ready));}
const spec=(old,op)=>({newBit:op===0?old:op-1,count:op===0?6:old===op-1?4:9,exit:op===0?old:op+1});
const options=seed=>({priority:['control','helper','random'][seed%3],idle:['hold','drain','random'][Math.floor(seed/3)%3],seed});
class Machine {
 constructor(w,logical,schedule,initialStage=false) {
  this.wire=bankWire(w);this.bits=encode(logical);this.ideal=this.bits.slice();
  this.stages=new Uint8Array(this.bits.length);this.random=randomOrder(schedule.seed);
  this.schedule=schedule;this.pending=new Set();this.contacts=0;this.charged=0;this.debt=0;
  if(initialStage)for(let i=0;i<this.bits.length;i++)this.setStage(i,i%3); // explicit initial legal boundary
 }
 setStage(i,s){this.debt+=s-this.stages[i];this.stages[i]=s;if(s)this.pending.add(i);else this.pending.delete(i);}
 idleOne(i){
  const s=parked(this.bits[i],this.stages[i]), tick=roomTick(s,true), p=roomCollect(tick.room);
  assert.equal(p.bit,this.bits[i]);assert.equal(p.stage,this.stages[i]-1);
  this.setStage(i,p.stage);this.contacts++;
 }
 idleReturns(){
  let n=this.schedule.idle==='hold'?0:this.schedule.idle==='drain'?this.debt:Math.floor(this.random()*3);
  while(n--&&this.pending.size){let j=Math.floor(this.random()*this.pending.size),i;for(const t of this.pending){if(j--===0){i=t;break;}}this.idleOne(i);}
 }
 invoke(k,op){
  // Only the external control entry is selected by the test. Retained
  // state and pending helpers carry forward from the previous call.
  let cursor=32*k+entries[op],idealCursor=cursor,S=0,L=0,n=0;
  const startContacts=this.contacts,startDebt=this.debt,startCharged=this.charged;
  do {
   assert.ok(++n<=64,'No first exit');
   const e=crossSL(this.wire,this.ideal,idealCursor);
   idealCursor=e.next;
   this.idleReturns();
   const site=cursor>>1,line=cursor&1,old=this.bits[site],stage=this.stages[site];
   const p=roomTravel(line,old,stage,()=>this.schedule.priority==='helper'||
     (this.schedule.priority==='random'&&this.random()<.5));
   const next=this.wire[site*3+p.channel];
   assert.ok(next!==-1&&Number.isInteger(next),'Dangling wire');
   const actual={site,entrance:line?'L':'S',old,out:p.channel,next,bit:p.bit};
   this.bits[site]=p.bit;this.setStage(site,p.stage);
   this.contacts+=p.n;this.charged+=line?12:2;cursor=next;line?L++:S++;
   compareCrossing(e,actual);
  }while(cursor>=0)
  assert.equal(idealCursor,cursor);assert.ok(equalBits(this.ideal,this.bits));
  assert.equal(this.contacts-startContacts+this.debt,this.charged-startCharged+startDebt);
  return {S,L,n,exit:-2-cursor,charged:this.charged-startCharged,contacts:this.contacts-startContacts,
    startDebt,endDebt:this.debt};
 }
}
let calls=0,visits=0,contacts=0,charged=0,startDebt=0,endDebt=0;
const runCall=(m,logical,k,op)=>{
 const ref=spec(logical[k],op),a=m.invoke(k,op);
 assert.equal(a.S,ref.count);assert.equal(a.L,ref.count);
 assert.equal(a.exit,4*k+ref.exit);assert.equal(a.charged,14*ref.count);
 logical[k]=ref.newBit;assert.ok(equalBits(m.bits,encode(logical)));
 calls++;visits+=a.n;contacts+=a.contacts;charged+=a.charged;startDebt+=a.startDebt;endDebt+=a.endDebt;
};
for(const w of [1,2,4,8]){
 for(let word=0;word<2**w;word++)for(let k=0;k<w;k++)for(let op=0;op<3;op++)for(let sched=0;sched<10;sched++){
  const bits=Array.from({length:w},(_,j)=>(word>>j)&1);
  const m=new Machine(w,bits,options(sched+1),Boolean(sched%2));
  runCall(m,bits,k,op);
 }
 console.log('PASS exhaustive width',w,'all starting words, addressed operations, 10 schedules');
}
// Persistent random sequences: no between-operation reset, including
// requests to the same logical bit and different callers.
for(const w of [1,8,32])for(let s=1;s<=10;s++){
 const random=randomOrder(1000+s);
 const bits=Array.from({length:w},()=>Math.floor(random()*2)),m=new Machine(w,bits,options(s),true);
 for(let j=0;j<128;j++)runCall(m,bits,Math.floor(random()*w),Math.floor(random()*3));
}
console.log('PASS persistent 128-call sequences at widths 1/8/32 ×10 schedules');
// Independently corrupt the wire traversed on first read. The fixed
// circuit now exits early, and the unchanged data spec must fail.
{
 const bits=[0],m=new Machine(1,bits,options(3));
 m.wire[1*3+2]=-2;assert.throws(()=>runCall(m,bits,0,0),assert.AssertionError);
}
console.log('PASS severed READ wire rejected');
assert.equal(contacts+endDebt,charged+startDebt);
console.log(JSON.stringify({calls,visits,contacts,charged,startDebt,endDebt,scope:'native abstract one-barrel event traces only, no physical geometry'},null,2));
