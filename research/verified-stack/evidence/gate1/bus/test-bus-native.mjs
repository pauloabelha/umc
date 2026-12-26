// Native room execution on the one shared 512-site bus graph.
// Re-evaluate every leaf independently in both ideal and native
// executors; actual observed exits choose all continuation rails.
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {pathToFileURL} from 'node:url';
import {join,resolve} from 'node:path';
const lab=resolve(process.argv[2]),r=JSON.parse(readFileSync(process.argv[3],'utf8')),
 g=JSON.parse(readFileSync(process.argv[4],'utf8'));
const {crossSL}=await import(pathToFileURL(join(lab,'sl-network.mjs')));
const {roomTravel,parked,roomTick,roomCollect,randomOrder,compareCrossing,equalBits}
 =await import(pathToFileURL(join(lab,'one-barrel-net.mjs')));
const n=g.sites,cut=2*n,w=Int32Array.from(g.routes.flat().map(p=>p<cut?p:-2-(p-cut)));
const readyBit=b=>b?r.ready1:r.ready0;
function ready(addr,x,y,A,B){
 const z=g.initialTemplate.slice();
 for(let i=0;i<2;i++){
  const k=1-i;z.splice(108*k,16,...readyBit((A>>i)&1));z.splice(108*k+16,16,...readyBit((B>>i)&1));
 }
 const logical=[...Array(6).fill(addr),x&1,x>>1,y&1,y>>1];
 for(let i=0;i<10;i++)z.splice(216+16*i,16,...readyBit(logical[i]));
 return Uint8Array.from(z);
}
function expected(addr,x,y,A,B,op){
 const sel=addr?y:x;
 if(op===0)return [addr,x,y,A,sel,0];
 if(op===1)return [addr,addr?x:B,addr?B:y,A,B,1];
 if(op===2||op===3)return [op-2,x,y,A,B,op];
 if(op===4||op===5){const z=A+B+op-4;return [addr,x,y,A,z%4,4+Math.floor(z/4)];}
 if(op===6){const z=(A+sel)%4;return [addr,addr?x:z,addr?z:y,A,z,23];}
 const p=op-7,k=Math.floor(p/6),i=1-k,kind=p%6,bit=kind<3?(A>>i)&1:(B>>i)&1;
 const exit=6+8*k+(kind<3?kind===0?bit:kind+1:kind===3?4+bit:kind+2);
 if(kind===1)A&=~(1<<i);if(kind===2)A|=1<<i;
 if(kind===4)B&=~(1<<i);if(kind===5)B|=1<<i;
 return [addr,x,y,A,B,exit];
}
class Machine{
 constructor(st,sched,owed=false){
  this.bits=ready(...st);this.ideal=this.bits.slice();this.wire=w.slice();
  this.stage=new Uint8Array(n);this.debt=0;this.charged=0;this.contacts=0;this.pending=new Set();
  this.prio=['control','helper','random'][sched%3];this.idle=['hold','drain','random'][Math.floor(sched/3)%3];
  this.rand=randomOrder(sched+1);
  if(owed)for(let j=0;j<n;j++)this.setStage(j,j%3);
 }
 setStage(j,s){this.debt+=s-this.stage[j];this.stage[j]=s;if(s)this.pending.add(j);else this.pending.delete(j);}
 idleReturns(){
  let k=this.idle==='hold'?0:this.idle==='drain'?this.debt:Math.floor(this.rand()*3);
  while(k--&&this.pending.size){let j=this.idle==='drain'?0:Math.floor(this.rand()*this.pending.size),i;for(const t of this.pending){if(j--===0){i=t;break;}}
   const old=this.bits[i],s=parked(old,this.stage[i]),p=roomCollect(roomTick(s,true).room);
   assert.equal(p.bit,old);assert.equal(p.stage,this.stage[i]-1);
   this.setStage(i,p.stage);this.contacts++;
  }
 }
 invoke(op,st){
  let p=g.entries[op],q=p,S=0,L=0,count=0;
  const s0=this.debt,n0=this.contacts,c0=this.charged;
  const [addr,x,y,A,B]=st,sel=addr?y:x,z=(A+sel)%4;
  const values=[[addr,x,y,A,sel],[addr,x,y,A,z],[addr,addr?x:z,addr?z:y,A,z],[addr,addr?x:z,addr?z:y,A,z]];
  let phase=0,carry=false,reads=new Set();
  const memEntries=[0,1].map(i=>2*(216+16*(6+2*addr+i))+3);
  while(p>=0){
   assert.ok(++count<=2000,'No first exit');
   if(op===6&&phase===3&&memEntries.includes(p))reads.add(p);
   const e=crossSL(this.wire,this.ideal,q);q=e.next;
   this.idleReturns();
   const site=p>>1,line=p&1,old=this.bits[site],stage=this.stage[site];
   const room=roomTravel(line,old,stage,()=>this.prio==='helper'||(this.prio==='random'&&this.rand()<.5));
   const next=this.wire[3*site+room.channel];assert.ok(next!==-1&&Number.isInteger(next),'Unwired');
   this.bits[site]=room.bit;this.setStage(site,room.stage);this.contacts+=room.n;this.charged+=line?12:2;line?L++:S++;
   compareCrossing(e,{site,entrance:line?'L':'S',old,out:room.channel,next,bit:room.bit});
   if(op===6&&next===g.aluExitProjection[Math.floor((A+sel)/4)])carry=true;
   if(op===6&&phase<4&&next===(g.checkpoints[phase].cursor<cut?g.checkpoints[phase].cursor:-2-(g.checkpoints[phase].cursor-cut))){
    assert.ok(equalBits(this.bits,ready(...values[phase])),'Program boundary full state mismatch');phase++;
   }
   p=next;
  }
  assert.equal(p,q);assert.ok(equalBits(this.bits,this.ideal));
  if(op===6){assert.equal(phase,4);assert.ok(carry);assert.equal(reads.size,2,'Both selected RAM cells must be actually read again');}
  assert.equal(this.contacts-n0+this.debt,this.charged-c0+s0);
  return {exit:-2-p,S,L,count,charged:this.charged-c0,contacts:this.contacts-n0,startDebt:s0,endDebt:this.debt};
 }
}
let calls=0,programs=0,visits=0,contacts=0,charged=0,startDebt=0,endDebt=0;
function checkCall(m,st,op){
 const ref=expected(...st,op),a=m.invoke(op,st);
 assert.equal(a.exit,ref[5]);assert.ok(equalBits(m.bits,ready(...ref.slice(0,5))));
 assert.equal(a.S,a.L);assert.equal(a.count,a.S+a.L);assert.equal(a.charged,7*a.count);
 calls++;if(op===6)programs++;visits+=a.count;contacts+=a.contacts;charged+=a.charged;startDebt+=a.startDebt;endDebt+=a.endDebt;
 return ref.slice(0,5);
}
// Every logical start and all 19 operations under native schedule.
for(let addr=0;addr<2;addr++)for(let x=0;x<4;x++)for(let y=0;y<4;y++)for(let A=0;A<4;A++)for(let B=0;B<4;B++){
 const st=[addr,x,y,A,B];
 for(let op=0;op<19;op++)checkCall(new Machine(st,3),st,op);
 for(let sched=1;sched<=10;sched++)checkCall(new Machine(st,sched,Boolean(sched%2)),st,6);
}
console.log('PASS all 9,728 graph operations and all 512 program starts ×10 native schedules');
// Persistent interleaving of public addressing, LOAD/STORE/ADD,
// individual A/B access and single-entry program in same graph.
for(let sched=1;sched<=10;sched++){
 const rr=randomOrder(1234+sched);let st=[1,1,2,3,0],m=new Machine(st,sched,true);
 for(let i=0;i<64;i++)st=checkCall(m,st,Math.floor(19*rr()));
}
console.log('PASS persistent mixed 64-op sequences ×10 schedules; no bit/helper reinitialization');
// Deliberately sever PROGRAM's real first marker input line. The run
// cannot satisfy all four actual boundary and readback conditions.
{
 const st=[1,1,2,3,0],m=new Machine(st,3);
 m.wire[3*(g.entries[6]>>1)+2]=-2-23;
 assert.throws(()=>checkCall(m,st,6),assert.AssertionError);
}
console.log('PASS severed program entry refused');
assert.equal(contacts+endDebt,charged+startDebt);
console.log(JSON.stringify({calls,programs,visits,contacts,charged,startDebt,endDebt,scope:'abstract native one-barrel schedule model'},null,2));
