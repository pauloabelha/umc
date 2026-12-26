// Independent word wiring generator and native event replay. The
// emitted Lean circuit/entry table is compared in full before traversal.
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {pathToFileURL} from 'node:url';
import {join,resolve} from 'node:path';
const lab=resolve(process.argv[2]),reg=JSON.parse(readFileSync(process.argv[3],'utf8')),
 g=JSON.parse(readFileSync(process.argv[4],'utf8')), words=JSON.parse(readFileSync(process.argv[5],'utf8'));
const {crossSL}=await import(pathToFileURL(join(lab,'sl-network.mjs')));
const {roomTravel,parked,roomTick,roomCollect,randomOrder,compareCrossing,equalBits}
 =await import(pathToFileURL(join(lab,'one-barrel-net.mjs')));
const n=g.sites,cut=2*n;
function makeWord(w){
 const wires=[],entries=[cut*(w-1)+g.entries[6],cut*(w-1)+g.entries[7]];
 for(let k=0;k<w;k++){
  for(let op=0;op<6;op++)entries.push(cut*k+g.entries[op]);
  for(const row of g.routes)for(const p of row){
   if(p<cut)wires.push(cut*k+p);
   else{
    const e=p-cut;
    if(e<8)wires.push(-2-(3+8*k+e));
    else if(e<10)wires.push(k?cut*(k-1)+g.entries[6+e-8]:-2-(e-8));
    else wires.push(-4);
   }
  }
 }
 return {width:w,sites:n*w,exitCount:3+8*w,wires,entries};
}
for(const f of words)assert.deepEqual(makeWord(f.width),f);
console.log('PASS exact Lean full width tables and all public ports at widths 1,2,4,8,32');
const pair=(a,b)=>[...(a?reg.ready1:reg.ready0),...(b?reg.ready1:reg.ready0),...g.markerReady];
const ready=st=>Uint8Array.from(st.flatMap(([a,b])=>pair(a,b)));
const copy=st=>st.map(([a,b])=>[a,b]);
const localSpec=(a,b,op)=>{
 if(op===0)return [a,b,a,18];if(op===1)return [0,b,2,a?9:4];if(op===2)return [1,b,3,a?4:9];
 if(op===3)return [a,b,4+b,18];if(op===4)return [a,0,6,b?13:8];if(op===5)return [a,1,7,b?8:13];
 const c=op-6,v=a+b+c;return [a,v%2,8+Math.floor(v/2),c?(a?30:71):(a?65:24)];
};
function spec(st,p){
 const x=copy(st);
 if(p<2){
  let c=p,count=0;
  for(let k=x.length-1;k>=0;k--){
   const [a,b,e,n]=localSpec(...x[k],6+c);x[k]=[a,b];c=e-8;count+=n;
  }
  return {state:x,exit:c,count};
 }else{
  const k=Math.floor((p-2)/6),op=(p-2)%6;
  const [a,b,exit,count]=localSpec(...x[k],op);x[k]=[a,b];
  return {state:x,exit:3+8*k+exit,count};
 }
}
class Machine{
 constructor(st,sched,owed=false){
  this.graph=makeWord(st.length);this.bits=ready(st);this.ideal=this.bits.slice();this.wire=Int32Array.from(this.graph.wires);
  this.stage=new Uint8Array(this.bits.length);this.debt=0;this.charged=0;this.contacts=0;this.pending=new Set();
  this.prio=['control','helper','random'][sched%3];this.idle=['hold','drain','random'][Math.floor(sched/3)%3];this.rand=randomOrder(sched+1);
  if(owed)for(let j=0;j<this.bits.length;j++)this.setStage(j,j%3);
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
 invoke(op){
  let p=this.graph.entries[op],q=p,S=0,L=0,count=0;
  const s0=this.debt,n0=this.contacts,c0=this.charged;
  while(p>=0){
   assert.ok(++count<=200*this.graph.width,'No first exit');
   const e=crossSL(this.wire,this.ideal,q);q=e.next;
   this.idleReturns();
   const site=p>>1,line=p&1,old=this.bits[site],stage=this.stage[site];
   const room=roomTravel(line,old,stage,()=>this.prio==='helper'||(this.prio==='random'&&this.rand()<.5));
   const next=this.wire[3*site+room.channel];assert.ok(next!==-1&&Number.isInteger(next),'Unwired');
   this.bits[site]=room.bit;this.setStage(site,room.stage);this.contacts+=room.n;this.charged+=line?12:2;line?L++:S++;
   compareCrossing(e,{site,entrance:line?'L':'S',old,out:room.channel,next,bit:room.bit});p=next;
  }
  assert.equal(p,q);assert.ok(equalBits(this.bits,this.ideal));
  assert.equal(this.contacts-n0+this.debt,this.charged-c0+s0);
  return {exit:-2-p,S,L,count,charged:this.charged-c0,contacts:this.contacts-n0,startDebt:s0,endDebt:this.debt};
 }
}
let calls=0,adds=0,visits=0,contacts=0,charged=0,startDebt=0,endDebt=0;
function checkCall(m,st,op){
 const ref=spec(st,op),r=m.invoke(op);
 assert.equal(r.exit,ref.exit);assert.equal(r.S,ref.count);assert.equal(r.L,ref.count);assert.equal(r.count,2*ref.count);
 assert.equal(r.charged,14*ref.count);assert.ok(equalBits(m.bits,ready(ref.state)));
 calls++;if(op<2)adds++;visits+=r.count;contacts+=r.contacts;charged+=r.charged;startDebt+=r.startDebt;endDebt+=r.endDebt;
 return ref.state;
}
for(const w of [1,2,4]){
 for(let a=0;a<2**w;a++)for(let b=0;b<2**w;b++)for(let c=0;c<2;c++)for(let sched=1;sched<=10;sched++){
  const st=Array.from({length:w},(_,i)=>[(a>>(w-1-i))&1,(b>>(w-1-i))&1]);
  const m=new Machine(st,sched,false);checkCall(m,st,c);
 }
 console.log('PASS exhaustive width',w,'whole ADD including carry-in and ten schedules');
}
for(const w of [8,32])for(let sched=1;sched<=10;sched++){
 const rand=randomOrder(58100+sched);let st=Array.from({length:w},()=>[+(rand()<.5),+(rand()<.5)]);
 const m=new Machine(st,sched,true);
 for(let j=0;j<32;j++){
  // Three ordinary operations then one single, continuous ADD traversal.
  for(let o=0;o<3;o++)st=checkCall(m,st,2+Math.floor(6*w*rand()));
  st=checkCall(m,st,Math.floor(rand()*2));
 }
}
console.log('PASS persistent mixed per-bit access + whole-word ADD widths8/32 ×10 schedules');
// Break one actual carry rail at the low physical cell. A full add may
// report a premature final carry but fails complete state / cost checks.
{
 const st=[[1,0],[1,1]],m=new Machine(st,3);
 for(let i=0;i<g.routes.length;i++)for(let p=0;p<3;p++)if(g.routes[i][p]===cut+9)m.wire[3*(n+i)+p]=-3;
 assert.throws(()=>checkCall(m,st,0),assert.AssertionError);
}
console.log('PASS severed inter-digit carry rail rejected');
assert.equal(contacts+endDebt,charged+startDebt);
console.log(JSON.stringify({calls,adds,visits,contacts,charged,startDebt,endDebt,scope:'native abstract event model, one ADD traversal per call'},null,2));
