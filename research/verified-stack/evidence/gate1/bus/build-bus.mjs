// Compose the exact Reg-backed two-bit word and serial-RAM first ten
// RegisterCell blocks, routing all data transfers via declared ports.
// No second ALU register is allocated. All caller context is retained
// in real S/L marker pairs, not a host register or assigned bit.
import assert from 'node:assert/strict';
import {readFileSync,writeFileSync} from 'node:fs';
import {pathToFileURL} from 'node:url';
import {join,resolve} from 'node:path';
const lab=resolve(process.argv[2]),
 r=JSON.parse(readFileSync(process.argv[3],'utf8')),
 cell=JSON.parse(readFileSync(process.argv[4],'utf8')),
 word=JSON.parse(readFileSync(process.argv[5],'utf8')).find(x=>x.width===2),
 ram=JSON.parse(readFileSync(process.argv[6],'utf8')), target=resolve(process.argv[7]);
const {Builder,crossSL}=await import(pathToFileURL(join(lab,'sl-network.mjs')));
assert.equal(word.sites,216);
const g=new Builder(), EXIT=Array.from({length:24},(_,j)=>-2-j), fault=EXIT[22];
// Actual ALU word sites 0..215. Negative global outputs will be wired
// only after their caller-return continuations have been constructed.
let awOutput=Array.from({length:word.exitCount},()=>[]);
for(let k=0;k<2;k++)for(let i=0;i<108;i++){
 const b=i<16?r.ready0[i]:i<32?r.ready0[i-16]:cell.markerReady[i-32];
 g.part('ALU'+k+'.'+i,b);
}
for(let i=0;i<word.sites;i++)for(let p=0;p<3;p++){
 const d=word.wires[i*3+p];
 if(d>=0)g.connect([i,p],d);else awOutput[-2-d].push([i,p]);
}
// Original serial RAM cells 0..9, address replicas and memory cells.
// The two old external register cells are not instantiated at all.
const ramBase=g.bits.length,ramCell=[];
for(let j=0;j<10;j++){
 const base=g.bits.length,out=[[],[],[],[]];
 for(let i=0;i<16;i++)g.part('RAM'+j+'.'+i,r.ready0[i]);
 for(let i=0;i<16;i++)for(let p=0;p<3;p++){
  const d=r.routes[i][p];if(d<32)g.connect([base+i,p],2*base+d);else out[d-32].push([base+i,p]);
 }
 ramCell.push({entry:r.entries.map(i=>2*base+i),out,base});
}
assert.equal(ramBase,216);
const linkOutput=(src,d)=>{for(const p of src)g.connect(p,d);};
const connectPort=(j,p,d)=>linkOutput(ramCell[j].out[p],d);
const ramCall=(j,op)=>ramCell[j].entry[op];
const externalExit=(k,e)=>EXIT[6+8*k+e];
const awIn=(k,op)=>word.entries[2+6*k+op];
const awOut=(k,e)=>awOutput[3+8*k+e];
const memory=(a,i)=>6+2*a+i;
// General reusable caller-return bank: calls may enter the same callee
// by different ports, but converge in the common physical return rails.
function callerBank(name,callees,returnPorts){
 const callers=callees.length;
 const m=returnPorts.map((_,v)=>Array.from({length:callers},(_,j)=>{
  const [scan,base]=g.pair(name+'.bank'+v+'.caller'+j,0);
  let channels=[base],n=returnPorts.length===1?2:3;
  while(channels.length<n)channels.push(...g.duplicate(name+'.marker',channels.shift()));
  return {scan,set:channels[0],restore:channels[1],clear:channels[2]};
 }));
 const entries=m[0].map(x=>x.set.input);
 for(let j=0;j<callers;j++)for(let v=0;v<m.length;v++)
  g.link(m[v][j].set,v+1<m.length?m[v+1][j].set.input:callees[j]);
 returnPorts.forEach((src,v)=>{
  linkOutput(src,m[v][0].scan.input);
  for(let j=0;j<callers;j++){
   const t=m[v][j];
   g.connect(t.scan.outputs[0],t.restore.input);
   g.link(t.restore,j+1<callers?m[v][j+1].scan.input:fault);
   if(m.length===2)g.connect(t.scan.outputs[1],m[1-v][j].clear.input);
  }
 });
 const finish=(v,j,d)=>m.length===2?g.link(m[1-v][j].clear,d):g.connect(m[v][j].scan.outputs[1],d);
 return {entries,finish,returnInputs:m.map(bank=>bank[0].scan.input)};
}
let data=[];
for(let i=0;i<2;i++){
 const k=1-i; // serial low-to-high vs physical ALU high-to-low
 const br=callerBank('BUS.B'+i+'.R',[awIn(k,3),awIn(k,3)],[awOut(k,4),awOut(k,5)]);
 const b0=callerBank('BUS.B'+i+'.W0',[awIn(k,4),awIn(k,4)],[awOut(k,6)]);
 const b1=callerBank('BUS.B'+i+'.W1',[awIn(k,5),awIn(k,5)],[awOut(k,7)]);
 // External A operation returns stay ordinary direct results;
 // external B returns emerge through caller-specific bank.
 for(let e=0;e<4;e++)linkOutput(awOut(k,e),externalExit(k,e));
 br.finish(0,0,externalExit(k,4));br.finish(1,0,externalExit(k,5));
 b0.finish(0,0,externalExit(k,6));b1.finish(0,0,externalExit(k,7));
 data.push({br,b0,b1,k,read:br.entries[1],writes:[b0.entries[1],b1.entries[1]]});
}
// ALU fault is actual fault, never completion.
linkOutput(awOutput[2],fault);
// RAM continuations use actual B ports with caller-return.
for(let j=0;j<6;j++)for(let e=0;e<4;e++){
 if(e<2){
  if(j<2)connectPort(j,e,ramCall(memory(e,j),0));
  else connectPort(j,e,ramCall(memory(e,Math.floor((j-2)/2)),1+(j-2)%2));
 }else connectPort(j,e,j<5?ramCall(j+1,e-1):EXIT[e]);
}
const rawLoad=ramCall(0,0),rawStore=data[0].read;
const rawLoadReturn=[],rawStoreReturn=[];
for(let j=6;j<10;j++){
 const i=(j-6)%2;
 for(let e=0;e<2;e++)connectPort(j,e,data[i].writes[e]);
 for(let e=2;e<4;e++){
  if(i===0)connectPort(j,e,data[1].read);
  else rawStoreReturn.push(...ramCell[j].out[e]);
 }
}
for(let i=0;i<2;i++){
 const {br,b0,b1}=data[i];
 br.finish(0,1,ramCall(2+2*i,0));br.finish(1,1,ramCall(3+2*i,0));
 // To expose the actual completed B write return before LOAD advance,
 // single-return marker hits are literal scan outputs. Capture their
 // terminal placeholders, then retarget after program banks built.
 if(i===0){b0.finish(0,1,ramCall(1,0));b1.finish(0,1,ramCall(1,0));}
 else {b0.finish(0,1,-1000);b1.finish(0,1,-1000);}
}
for(let i=0;i<g.wires.length;i++)for(let p=0;p<3;p++)if(g.wires[i][p]===-1000){g.wires[i][p]=-1;rawLoadReturn.push([i,p]);}
// Static single-entry program: LOAD→ADD0→STORE→READ via actual LOAD.
// Three LOAD callers, two STORE callers, three ADD callers distinguish
// independent external commands from the program's continuations.
const load=callerBank('CMD.LOAD',[rawLoad,rawLoad,rawLoad],[rawLoadReturn]);
const add=callerBank('CMD.ADD',[word.entries[0],word.entries[1],word.entries[0]],[awOutput[0],awOutput[1]]);
const store=callerBank('CMD.STORE',[rawStore,rawStore],[rawStoreReturn]);
load.finish(0,0,EXIT[0]);load.finish(0,1,add.entries[2]);load.finish(0,2,EXIT[23]);
add.finish(0,0,EXIT[4]);add.finish(1,0,EXIT[5]);add.finish(0,1,EXIT[4]);add.finish(1,1,EXIT[5]);
add.finish(0,2,store.entries[1]);add.finish(1,2,store.entries[1]);
store.finish(0,0,EXIT[1]);store.finish(0,1,load.entries[2]);
const publicPorts=[load.entries[0],store.entries[0],ramCall(0,1),ramCall(0,2),add.entries[0],add.entries[1],load.entries[1]];
for(let k=0;k<2;k++){
 const v=data[1-k];
 publicPorts.push(awIn(k,0),awIn(k,1),awIn(k,2),v.br.entries[0],v.b0.entries[0],v.b1.entries[0]);
}
assert.ok(g.wires.every(ws=>ws.every(d=>Number.isInteger(d)&&d!==-1)));
const ramPortProjection=data.flatMap(d=>[d.read,...d.writes]);
const ramExitProjection=[fault,store.returnInputs[0],EXIT[2],EXIT[3]];
const mapOldRAM=d=>{
 if(d<0)return ramExitProjection[-2-d];
 if(d<320)return 2*ramBase+d;
 const i=Math.floor((d-320)/32),p=(d-320)%32,op=r.entries.indexOf(p);
 assert.ok(op>=0&&i<2);return ramPortProjection[3*i+op];
};
assert.equal(ram.sites,192);
for(let j=0;j<160;j++)for(let p=0;p<3;p++)
 assert.equal(g.wires[ramBase+j][p],mapOldRAM(ram.wire[3*j+p]),`serial RAM projection ${j},${p}`);
const aluExitProjection=awOutput.map(src=>{
 const q=src.map(([i,p])=>g.wires[i][p]);assert.equal(new Set(q).size,1);return q[0];
});
for(let j=0;j<216;j++)for(let p=0;p<3;p++){
 const old=word.wires[3*j+p];assert.equal(g.wires[j][p],old>=0?old:aluExitProjection[-2-old]);
}
const n=g.bits.length,cut=2*n,wire=Int32Array.from(g.wires.flat());
const readyBit=b=>b?r.ready1:r.ready0;
const ready=(addr,x,y,A,B)=>{
 const z=g.bits.slice();
 for(let i=0;i<2;i++){
  const k=1-i;z.splice(108*k,16,...readyBit((A>>i)&1));z.splice(108*k+16,16,...readyBit((B>>i)&1));
 }
 const logical=[...Array(6).fill(addr),x&1,x>>1,y&1,y>>1];
 for(let i=0;i<10;i++)z.splice(ramBase+16*i,16,...readyBit(logical[i]));
 return Uint8Array.from(z);
};
const code=d=>d>=0?d:cut+(-2-d),routes=g.wires.map(ws=>ws.map(code));
const results=[];
const commands=['LOAD','STORE','SET0','SET1','ADD0','ADD1','PROGRAM'];
function expected(addr,x,y,A,B,op){
 const selected=addr?y:x;
 if(op===0)return [addr,x,y,A,selected,0];
 if(op===1)return [addr,addr?x:B,addr?B:y,A,B,1];
 if(op===2||op===3)return [op-2,x,y,A,B,op];
 if(op===4||op===5){let v=A+B+op-4;return [addr,x,y,A,v%4,4+Math.floor(v/4)];}
 if(op===6){let z=(A+selected)%4;return [addr,addr?x:z,addr?z:y,A,z,23];}
 let port=op-7,k=Math.floor(port/6),i=1-k,kind=port%6,bit=kind<3?(A>>i)&1:(B>>i)&1;
 let out=kind<3?kind===0?bit:kind+1:kind===3?4+bit:kind+2;
 if(kind===1)A=A&~(1<<i);if(kind===2)A=A|(1<<i);
 if(kind===4)B=B&~(1<<i);if(kind===5)B=B|(1<<i);
 return [addr,x,y,A,B,6+8*k+out];
}
function run(st,op){
 const initial=ready(...st),bits=initial.slice(),events=[];
 let cursor=publicPorts[op],S=0,L=0;
 while(cursor>=0){assert.ok(events.length<20000,'No completion');
  const e=crossSL(wire,bits,cursor);cursor=e.next;events.push(e);e.entrance==='L'?L++:S++;}
 const ref=expected(...st,op),out=-2-cursor;
 assert.deepEqual(bits,ready(...ref.slice(0,5)));assert.equal(out,ref[5]);
 return {initial,bits,events,out,S,L,charged:2*S+12*L,ref};
}
let cases=0,visits=0,range=[Infinity,0],witness;
for(let addr=0;addr<2;addr++)for(let x=0;x<4;x++)for(let y=0;y<4;y++)for(let A=0;A<4;A++)for(let B=0;B<4;B++){
 for(let op=0;op<publicPorts.length;op++){
  let q=run([addr,x,y,A,B],op);cases++;visits+=q.events.length;
  if(op===6){range[0]=Math.min(range[0],q.events.length);range[1]=Math.max(range[1],q.events.length);}
  // Nontrivial chosen program: addr 1, x=1,y=2, A=3,B=0;
  // load B=2, add B=1 with carry1, store selected y=1,
  // final readback B=1. All untouched values checked.
  if(addr===1&&x===1&&y===2&&A===3&&B===0&&op===6)witness=q;
 }
}
assert.ok(witness);
const checkpoints=[{label:'afterLOAD',cursor:add.entries[2],values:[1,1,2,3,2]},
 {label:'afterADD0',cursor:store.entries[1],values:[1,1,2,3,1]},
 {label:'afterSTORE',cursor:load.entries[2],values:[1,1,1,3,1]},
 {label:'afterREADback',cursor:EXIT[23],values:[1,1,1,3,1]}];
let running=witness.initial.slice(),checkpointIndex=0;
for(let j=0;j<witness.events.length;j++){
 const event=witness.events[j];running[event.site]=event.bit;
 if(event.next===checkpoints[checkpointIndex]?.cursor){
  const cp=checkpoints[checkpointIndex++];cp.steps=j+1;assert.deepEqual(running,ready(...cp.values));
 }
}
assert.equal(checkpointIndex,4);
const carryWitness=witness.events.findIndex(event=>event.next===aluExitProjection[1]);
assert.ok(carryWitness>=0&&carryWitness<checkpoints[1].steps);
const meta={sites:n,exitCount:EXIT.length,routes,entries:publicPorts,initialTemplate:g.bits,
 ramBase,markerBase:376,ramPortProjection:ramPortProjection.map(code),ramExitProjection:ramExitProjection.map(code),aluExitProjection:aluExitProjection.map(code),expectedWitness:{start:[1,1,2,3,0],finish:witness.ref,
 visits:witness.events.length,S:witness.S,L:witness.L,charged:witness.charged},
 commands,checkpoints:checkpoints.map(cp=>({...cp,cursor:code(cp.cursor)})),carryWitness,coverage:{cases,visits,programRange:range}};
writeFileSync(target,JSON.stringify(meta,null,2)+'\n');
writeFileSync(target.replace(/\.json$/,'-witness.json'),JSON.stringify({start:publicPorts[6],initial:Array.from(witness.initial),
 events:witness.events.map(e=>({site:e.site,inlet:e.entrance==='L'?1:0,old:e.old,outlet:e.out,new:e.bit,next:code(e.next)})),
 finish:cut+witness.out,expected:Array.from(witness.bits)})+'\n');
console.log(JSON.stringify({sites:n,entries:publicPorts,coverage:meta.coverage,witness:meta.expectedWitness,checkpoints:meta.checkpoints,carryWitness},null,2));
