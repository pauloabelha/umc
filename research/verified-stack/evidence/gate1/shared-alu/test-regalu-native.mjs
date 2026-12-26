// Test the exact exported shared Reg-backed arithmetic netlist against
// its data-independent read/write/add spec. The native room executor
// follows only literal local transitions and actual wire destinations.
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {pathToFileURL} from 'node:url';
import {join,resolve} from 'node:path';
const lab=resolve(process.argv[2]), reg=JSON.parse(readFileSync(process.argv[3],'utf8')),
 g=JSON.parse(readFileSync(process.argv[4],'utf8')), formal=JSON.parse(readFileSync(process.argv[5],'utf8'));
for(const [k,v] of Object.entries(formal))assert.deepEqual(g[k],v);
const {crossSL}=await import(pathToFileURL(join(lab,'sl-network.mjs')));
const {roomTravel, parked, roomTick, roomCollect, randomOrder, compareCrossing,equalBits}
 =await import(pathToFileURL(join(lab,'one-barrel-net.mjs')));
const n=g.sites,cut=2*n;
const w=Int32Array.from(g.routes.flat().map(v=>v<cut?v:-2-(v-cut)));
const ready=(a,b)=>Uint8Array.from([...(a?reg.ready1:reg.ready0),...(b?reg.ready1:reg.ready0),...g.markerReady]);
const spec=(a,b,op)=>{
 if(op===0)return [a,b,a,18];
 if(op===1)return [0,b,2,a?9:4];
 if(op===2)return [1,b,3,a?4:9];
 if(op===3)return [a,b,4+b,18];
 if(op===4)return [a,0,6,b?13:8];
 if(op===5)return [a,1,7,b?8:13];
 const c=op-6,v=a+b+c;return [a,v%2,8+Math.floor(v/2),c?(a?30:71):(a?65:24)];
};
class Machine{
 constructor(a,b,sched,owed=false){
  this.bits=ready(a,b);this.ideal=this.bits.slice();this.stage=new Uint8Array(n);
  this.debt=0;this.charged=0;this.contacts=0;this.pending=new Set();this.wire=w.slice();
  this.prio=['control','helper','random'][sched%3];this.idle=['hold','drain','random'][Math.floor(sched/3)%3];
  this.rand=randomOrder(sched+1);
  if(owed)for(let j=0;j<n;j++)this.setStage(j,j%3);
 }
 setStage(j,s){this.debt+=s-this.stage[j];this.stage[j]=s;if(s)this.pending.add(j);else this.pending.delete(j);}
 idleReturns(){
  let k=this.idle==='hold'?0:this.idle==='drain'?this.debt:Math.floor(this.rand()*3);
  while(k--&&this.pending.size){let j=Math.floor(this.rand()*this.pending.size),i;for(const t of this.pending){if(j--===0){i=t;break;}}
   const old=this.bits[i],s=parked(old,this.stage[i]),p=roomCollect(roomTick(s,true).room);
   assert.equal(p.bit,old);assert.equal(p.stage,this.stage[i]-1);
   this.setStage(i,p.stage);this.contacts++;
  }
 }
 invoke(op){
  let p=g.entries[op],q=p,S=0,L=0,count=0;
  const s0=this.debt,n0=this.contacts,c0=this.charged;
  while(p>=0){
   assert.ok(++count<500,'No first exit');
   const e=crossSL(this.wire,this.ideal,q);q=e.next;
   this.idleReturns();
   const site=p>>1,line=p&1,old=this.bits[site],stage=this.stage[site];
   const room=roomTravel(line,old,stage,()=>this.prio==='helper'||(this.prio==='random'&&this.rand()<.5));
   const next=this.wire[3*site+room.channel];
   assert.ok(next!==-1&&Number.isInteger(next),'Unwired');
   this.bits[site]=room.bit;this.setStage(site,room.stage);this.contacts+=room.n;this.charged+=line?12:2;line?L++:S++;
   compareCrossing(e,{site,entrance:line?'L':'S',old,out:room.channel,next,bit:room.bit});
   p=next;
  }
  assert.equal(p,q);assert.ok(equalBits(this.bits,this.ideal));
  assert.equal(this.contacts-n0+this.debt,this.charged-c0+s0);
  return {exit:-2-p,S,L,count,charged:this.charged-c0,contacts:this.contacts-n0,startDebt:s0,endDebt:this.debt};
 }
}
let calls=0,visits=0,contacts=0,charged=0,startDebt=0,endDebt=0;
function checkCall(m,state,op){
 const [a,b,e,cost]=spec(...state,op),r=m.invoke(op);
 assert.equal(r.exit,e);assert.equal(r.S,cost);assert.equal(r.L,cost);
 assert.equal(r.count,2*cost);assert.equal(r.charged,14*cost);assert.ok(equalBits(m.bits,ready(a,b)));
 calls++;visits+=r.count;contacts+=r.contacts;charged+=r.charged;startDebt+=r.startDebt;endDebt+=r.endDebt;
 return [a,b];
}
for(let a=0;a<2;a++)for(let b=0;b<2;b++)for(let op=0;op<8;op++)for(let next=0;next<8;next++)for(let sched=1;sched<=10;sched++){
 const m=new Machine(a,b,sched,Boolean(sched%2));const state=checkCall(m,[a,b],op);checkCall(m,state,next);
}
console.log('PASS 4 initial A/B states ×8 first ops ×8 second ops ×10 schedules; actual state carried forward');
for(let sched=1;sched<=10;sched++){
 const rand=randomOrder(92348+sched);let state=[+(rand()<.5),+(rand()<.5)];const m=new Machine(...state,sched,true);
 for(let j=0;j<128;j++)state=checkCall(m,state,Math.floor(8*rand()));
}
console.log('PASS 128 persistent mixed read/write/ADD calls ×10 schedules');
// A write followed by ADD followed by read uses the same B block; no
// output-state projection is supplied to the next call.
{
 const m=new Machine(0,0,3);let s=checkCall(m,[0,0],2);s=checkCall(m,s,6);s=checkCall(m,s,3);assert.deepEqual(s,[1,1]);
}
{
 const m=new Machine(1,0,3);m.wire[3*(g.entries[6]>>1)+2]=-2-8;
 assert.throws(()=>checkCall(m,[1,0],6),assert.AssertionError);
}
console.log('PASS actual AW1→ADD0→BR sequence and severed add-entry wire rejection');
assert.equal(contacts+endDebt,charged+startDebt);
console.log(JSON.stringify({sites:n,calls,visits,contacts,charged,startDebt,endDebt,scope:'abstract native one-barrel event model'},null,2));
