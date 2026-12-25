import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {pathToFileURL} from 'node:url';
import {join,resolve} from 'node:path';
const lab=resolve(process.argv[2]), graphs=JSON.parse(readFileSync(process.argv[3],'utf8'));
const {Builder,crossSL}=await import(pathToFileURL(join(lab,'sl-network.mjs')));
const {roomTravel,parked,roomTick,roomCollect,randomOrder,compareCrossing,equalBits}
 =await import(pathToFileURL(join(lab,'one-barrel-net.mjs')));
const options=seed=>({priority:['control','helper','random'][seed%3],idle:['hold','drain','random'][Math.floor(seed/3)%3],seed});
let calls=0,visits=0,contacts=0,charged=0,startDebt=0,endDebt=0;
for(const graph of graphs){
 const {n,target,sites,wires,entries,start0,start1}=graph;
 assert.equal(sites,4*n+16);
 const getState=b=>b?start1:start0;
 // Independently build marker banks using the same existing primitive
 // generator and compare every wire, including the shared actual callee.
 const g=new Builder(),marks=[];
 for(let i=0;i<n;i++){
   const [scan,base]=g.pair('caller'+i,0);
   const [set,restore]=g.duplicate('aux'+i,base);
   marks.push({scan,set,restore});
 }
 const r=g.reader('R',2),w0=g.reader('W0',0),w1=g.reader('W1',0);
 for(let v=0;v<2;v++){g.connect(r.read.outputs[v],r.restore[v].input);g.link(r.restore[v],-2);}
 g.connect(w0.read.outputs[0],w0.restore[0].input);g.link(w0.restore[0],target?-2:marks[n-1].scan.input);
 g.connect(w0.read.outputs[1],r.writes[0].input);g.link(r.writes[0],w1.restore[0].input);g.link(w1.restore[0],target?-2:marks[n-1].scan.input);
 g.connect(w1.read.outputs[1],w1.restore[1].input);g.link(w1.restore[1],target?marks[n-1].scan.input:-2);
 g.connect(w1.read.outputs[0],r.writes[1].input);g.link(r.writes[1],w0.restore[1].input);g.link(w0.restore[1],target?marks[n-1].scan.input:-2);
 marks.forEach(({scan,set,restore},i)=>{
  g.connect(scan.outputs[0],restore.input);g.connect(scan.outputs[1],-4-i);
  g.link(set,(target?w1:w0).read.input);g.link(restore,i?marks[i-1].scan.input:-2);
 });
 assert.deepEqual(g.wires.flat(),wires);assert.deepEqual(g.bits,start0);
 class Machine {
  constructor(old,seed,initialStage=true){
   this.bits=Uint8Array.from(getState(old));this.ideal=this.bits.slice();
   this.stage=Uint8Array.from({length:sites},(_,i)=>initialStage?i%3:0);
   this.debt=this.stage.reduce((a,b)=>a+b,0);this.opts=options(seed);this.rand=randomOrder(seed);
   this.wire=Int32Array.from(wires);
  }
  idle(){
   let num=this.opts.idle==='hold'?0:this.opts.idle==='drain'?this.debt:Math.floor(this.rand()*3);
   let used=0;
   while(num--&&this.debt){
    const pending=Array.from(this.stage.keys()).filter(i=>this.stage[i]);
    const i=pending[Math.floor(this.rand()*pending.length)];
    const p=roomCollect(roomTick(parked(this.bits[i],this.stage[i]),true).room);
    assert.equal(p.bit,this.bits[i]);assert.equal(p.stage,this.stage[i]-1);
    this.stage[i]=p.stage;this.debt--;used++;
   }
   return used;
  }
  invoke(i,old){
   let c=entries[i],q=c,S=0,L=0,raw=0,d0=this.debt;
   const N=6+(old===Number(target)?8:18)+8*(n-1-i)+2;
   do {
    assert.ok(S+L<N,'too many visits');
    const e=crossSL(this.wire,this.ideal,q);q=e.next;raw+=this.idle();
    const k=c>>1,line=c&1,old=this.bits[k],phase=this.stage[k];
    const p=roomTravel(line,old,phase,()=>this.opts.priority==='helper'||(this.opts.priority==='random'&&this.rand()<.5));
    const next=this.wire[3*k+p.channel],actual={site:k,entrance:line?'L':'S',old,out:p.channel,next,bit:p.bit};
    compareCrossing(e,actual);this.bits[k]=p.bit;this.stage[k]=p.stage;this.debt+=p.stage-phase;
    raw+=p.n;c=next;line?L++:S++;
   }while(c>=0);
   assert.equal(c,-4-i);assert.equal(q,c);assert.equal(S,N/2);assert.equal(L,N/2);
   assert.ok(equalBits(this.ideal,this.bits));assert.ok(equalBits(this.bits,Uint8Array.from(getState(target))));
   assert.equal(raw+this.debt,7*N+d0);
   calls++;visits+=N;contacts+=raw;charged+=7*N;startDebt+=d0;endDebt+=this.debt;
  }
 }
 for(let old=0;old<2;old++)for(let i=0;i<n;i++)for(let seed=1;seed<=10;seed++){
  const m=new Machine(old,seed);m.invoke(i,old);m.invoke((i+1)%n,Number(target));
 }
 const bad=new Machine(0,1,false);bad.wire[(entries[0]>>1)*3+2]=-2;
 assert.throws(()=>bad.invoke(0,0),assert.AssertionError);
 console.log('PASS',n,'callers target',Number(target),'all initial bits × 10 schedules × repeated calls; cut rejected');
}
assert.equal(contacts+endDebt,charged+startDebt);
console.log(JSON.stringify({calls,visits,contacts,charged,startDebt,endDebt}));
