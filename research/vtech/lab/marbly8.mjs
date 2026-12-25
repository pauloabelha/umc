// Fixed Harvard Marbly-8 prototype. Four physical registers A/B/C/D,
// 16 ROM words (4 opcode + 8 operand bits). PC is marble location.
// All micro-IR references are elaboration-time only; runtime uses wire+bits.
import {Builder,crossSL} from './sl-network.mjs';
import {buildFlagWord} from './register-flag-word.mjs';
const HALT=-2,FAULT=-3,REF=-1000000;
export const OPCODES=Object.freeze(['HALT','JMP','MOVCB','ADD','MOVAC','DECD','JNZD','LDID','LDIB','LDIA','LOAD','STORE','MOVBC','MOVCA','SUB','MOVDB']);
export function makeMarbly8(reg,{appendRAM=null,slots=16}={}){
 if(slots!==16&&slots!==8)throw Error('ROM slots must be 8 or 16');
 const w=8,pw=Math.log2(slots),g=new Builder(),nodes=[],groups=new Map(),rom=[];
 const node=r=>{const id=nodes.push(r)-1;return REF-id;};
 const group=(name,entry,outs)=>{if(groups.has(name))throw Error('duplicate group '+name);groups.set(name,{name,entry,outs,callers:[]});};
 const call=(name,...next)=>node({type:'call',name,next});
 const readRom=(pc,field,k,z,o)=>node({type:'rom',pc,field,k,next:[z,o]});
 const pcRefs=Array.from({length:slots},()=>node({type:'alias',to:null}));
 const link=(src,d)=>src.forEach(o=>g.connect(o,d));
 const regBases={A:[],B:[],C:[],D:[]};
 const aw=buildFlagWord(w,reg),awOut=Array.from({length:aw.terminalCount},()=>[]);
 const awReady=aw.ready(0,0);
 aw.names.forEach((name,i)=>g.part('alu.'+name,awReady[i]));
 for(let i=0;i<aw.sites;i++)for(let p=0;p<3;p++){
  const d=aw.wire[3*i+p];if(d>=0)g.connect([i,p],d);else awOut[-2-d].push([i,p]);
 }
 for(let i=0;i<w;i++){
  const k=w-1-i,base=k*aw.cell.sites;regBases.A[i]=base;regBases.B[i]=base+16;
  for(const [r,j] of [['A',0],['B',3]]){
   const e=16+8*k+(r==='B'?4:0);
   group(r+i+'R',aw.localEntry(i,j),[awOut[e],awOut[e+1]]);
   group(r+i+'W0',aw.localEntry(i,j+1),[awOut[e+2]]);
   group(r+i+'W1',aw.localEntry(i,j+2),[awOut[e+3]]);
  }
 }
 group('ADD',aw.entries[0],[awOut[0],awOut[1]]);
 group('SUB',aw.entries[2],[awOut[2],awOut[3]]);
 for(let e=4;e<16;e++)link(awOut[e],FAULT);
 for(const r of ['C','D'])for(let i=0;i<w;i++){
  const base=g.bits.length,out=Array.from({length:4},()=>[]);regBases[r][i]=base;
  reg.ready0.forEach((b,j)=>g.part(r+i+'.'+j,b));
  reg.routes.forEach((row,j)=>row.forEach((d,p)=>{
   if(d<32)g.connect([base+j,p],2*base+d);else out[d-32].push([base+j,p]);
  }));
  const [re,w0,w1]=reg.entries.map(x=>2*base+x);
  group(r+i+'R',re,[out[0],out[1]]);
  group(r+i+'W0',w0,[out[2]]);group(r+i+'W1',w1,[out[3]]);
 }
 const r=(reg,k,z,o)=>call(reg+k+'R',z,o);
 const wr=(reg,k,b,d)=>call(reg+k+'W'+b,d);
 let ram=null;const doneGroup=new Map();
 if(appendRAM){
  // placeholders are distinct from an IR reference and will be collected
  // as actual completion port sources after RAM is appended.
  const DONE=-2000000,done=(d,v)=>DONE-2-2*d-v;
  const base=g.bits.length;
  ram=appendRAM(g,reg,{read:(i,z,o)=>r('B',i,z,o),write:(i,b,d)=>wr('B',i,b,d),loadDone:DONE,storeDone:DONE-1,setDone:done});
  const end=g.bits.length;
  const ports=new Map();
  for(let j=base;j<end;j++)for(let p=0;p<3;p++){
   const d=g.wires[j][p];
   if(d<=DONE){if(!ports.has(d))ports.set(d,[]);ports.get(d).push([j,p]);g.wires[j][p]=-1;}
  }
  const ramGroup=(name,entry,terminal)=>{group(name,entry,[ports.get(terminal)??[]]);doneGroup.set(terminal,name);};
  ramGroup('LOAD',ram.loadEntry,DONE);
  ramGroup('STORE',ram.storeEntry,DONE-1);
  for(let d=0;d<4;d++)for(let v=0;v<2;v++)ramGroup('SET'+d+v,ram.setEntries[d][v],done(d,v));
 }
 function decode(pc,field,bits,leaf,k=0,cur=0){
  if(k===bits)return leaf(cur);
  const z=decode(pc,field,bits,leaf,k+1,cur),o=decode(pc,field,bits,leaf,k+1,cur+2**k);
  return readRom(pc,field,k,z,o);
 }
 const move=(dst,src,d)=>{let next=d;for(let i=w-1;i>=0;i--)next=r(src,i,wr(dst,i,0,next),wr(dst,i,1,next));return next;};
 const loadImm=(pc,dst,d)=>{let next=d;for(let i=w-1;i>=0;i--)next=readRom(pc,'arg',i,wr(dst,i,0,next),wr(dst,i,1,next));return next;};
 const dec=(dst,d)=>{let next=d;for(let i=w-1;i>=0;i--)next=r(dst,i,wr(dst,i,1,next),wr(dst,i,0,d));return next;};
 const branchNZ=(pc,dst,fall)=>{const yes=decode(pc,'arg',pw,i=>pcRefs[i]);let next=fall;for(let i=w-1;i>=0;i--)next=r(dst,i,next,yes);return next;};
 const ramOp=(pc,op,d)=>{if(!ram)return FAULT;let next=call(op,d);for(let i=3;i>=0;i--)next=readRom(pc,'arg',i,call('SET'+(3-i)+0,next),call('SET'+(3-i)+1,next));return next;};
 for(let pc=0;pc<slots;pc++){
  const next=pc+1<slots?pcRefs[pc+1]:FAULT,
    cases=[HALT,decode(pc,'arg',pw,i=>pcRefs[i]),move('C','B',next),call('ADD',next,next),
      move('A','C',next),dec('D',next),branchNZ(pc,'D',next),loadImm(pc,'D',next),loadImm(pc,'B',next),
      loadImm(pc,'A',next),ramOp(pc,'LOAD',next),ramOp(pc,'STORE',next),move('B','C',next),
      move('C','A',next),call('SUB',next,next),move('D','B',next)];
  nodes[REF-pcRefs[pc]].to=decode(pc,'op',4,i=>cases[i]);
 }
 // Assign caller contexts and allocate explicit one-hot banks. No caller
 // or operation metadata will enter the runtime step rule.
 for(let id=0;id<nodes.length;id++){
  const a=nodes[id];
  if(a.type==='call'){
   const gr=groups.get(a.name);if(!gr)throw Error('Undefined group '+a.name);
   assertOutletCount(gr,a);gr.callers.push(id);
  }else if(a.type==='rom'){
   const q=g.reader('ROM.'+a.pc+'.'+a.field+a.k+'.copy'+id,0);a.entry=q.read.input;
   rom.push({pc:a.pc,field:a.field,k:a.k,site:q.bitSite,reader:q,node:a});
  }
 }
 const canonicalBase=g.bits.length;
 function callerBank(gr){
  const nc=gr.callers.length,k=gr.outs.length;
  if(!nc){for(const src of gr.outs)link(src,FAULT);return;}
  if(k!==1&&k!==2)throw Error('unsupported result arity');
  // reverse scan order matches proof of arbitrary n caller marker bank.
  const banks=gr.outs.map((_,v)=>Array.from({length:nc},(_,j)=>{
   const [scan,base]=g.pair(gr.name+'.bank'+v+'.caller'+j,0),channels=[base];
   while(channels.length<(k===1?2:3))channels.push(...g.duplicate(gr.name+'.mark',channels.shift()));
   return {scan,set:channels[0],restore:channels[1],clear:channels[2]};
  }));
  for(let j=0;j<nc;j++){
   nodes[gr.callers[j]].entry=banks[0][j].set.input;
   for(let v=0;v<k;v++)g.link(banks[v][j].set,v+1<k?banks[v+1][j].set.input:gr.entry);
  }
  gr.returnInputs=banks.map(b=>b[nc-1].scan.input);
  gr.outs.forEach((src,v)=>{
   link(src,banks[v][nc-1].scan.input);
   for(let j=0;j<nc;j++){
    const t=banks[v][j];
    g.connect(t.scan.outputs[0],t.restore.input);g.link(t.restore,j?banks[v][j-1].scan.input:FAULT);
    if(k===2)g.connect(t.scan.outputs[1],banks[1-v][j].clear.input);
   }
  });
  gr.finish=(v,j,d)=>k===2?g.link(banks[1-v][j].clear,d):g.connect(banks[v][j].scan.outputs[1],d);
 }
 for(const gr of groups.values())callerBank(gr);
 const resolve=(d,depth=0)=>{
  if(d>REF)return d;
  if(doneGroup.has(d))return groups.get(doneGroup.get(d)).returnInputs[0];
  if(depth>16)throw Error('cyclic IR alias');
  const a=nodes[REF-d];if(!a)throw Error('Unresolved '+d);
  return a.type==='alias'?resolve(a.to,depth+1):a.entry;
 };
 for(const gr of groups.values())gr.callers.forEach((id,j)=>nodes[id].next.forEach((d,v)=>gr.finish(v,j,resolve(d))));
 for(const {reader:q,node:a} of rom)for(let v=0;v<2;v++){
  g.connect(q.read.outputs[v],q.restore[v].input);g.link(q.restore[v],resolve(a.next[v]));
 }
 for(let j=0;j<g.wires.length;j++)for(let o=0;o<3;o++)if(g.wires[j][o]<=REF)g.wires[j][o]=resolve(g.wires[j][o]);
 const wire=Int32Array.from(g.wires.flat());if(wire.some(x=>x===-1||x<FAULT||x>=2*g.bits.length))throw Error('Invalid final wire');
 if(ram){
  ram.portProjection=ram.readEntries.map((x,i)=>[resolve(x),...ram.writeEntries[i].map(x=>resolve(x))]);
  ram.exitProjection=Array.from(doneGroup.entries()).map(([code,name])=>({name,port:resolve(code)}));
  ram.rawStoreEntry=resolve(ram.storeEntry);
 }
 const entries=pcRefs.map(x=>resolve(x));if(new Set(entries).size!==slots)throw Error('PC entry alias');
 return {sites:g.bits.length,wire,entries,names:g.names,initial:Uint8Array.from(g.bits),rom:rom.map(({pc,field,k,site})=>({pc,field,k,site})),regBases,reg,slots,ram,canonicalBase};
}
function assertOutletCount(gr,a){if(gr.outs.length!==a.next.length||gr.outs.some(o=>!Array.isArray(o)))throw Error('Output mismatch '+gr.name);}
export function romWord(op,arg=0){if(typeof op==='string')op=OPCODES.indexOf(op);if(!Number.isInteger(op)||!Number.isInteger(arg)||op<0||op>15||arg<0||arg>255)throw Error('Invalid word');return {op,arg};}
export function loadProgram(cpu,program,regs={A:0,B:0,C:0,D:0}){
 if(program.length>cpu.slots)throw Error('Program capacity');
 for(const w of program){if(!w||typeof w.op!=='number'||typeof w.arg!=='number')throw Error('Invalid ROM object');romWord(w.op,w.arg);}
 for(const r of ['A','B','C','D'])if(!Number.isInteger(regs[r])||regs[r]<0||regs[r]>255)throw Error('Invalid register initialization');
 const bits=cpu.initial.slice(),padded=Array.from({length:cpu.slots},(_,i)=>program[i]??romWord('HALT'));
 for(const {pc,field,k,site} of cpu.rom){const v=(padded[pc][field]>>k)&1;bits[site]=v;bits[site+1]=v;}
 for(const r of ['A','B','C','D'])for(let k=0;k<8;k++)bits.set((regs[r]>>k)&1?cpu.reg.ready1:cpu.reg.ready0,cpu.regBases[r][k]);
 return bits;
}
export function inspect(cpu,bits,cursor){
 const values=Object.fromEntries(['A','B','C','D'].map(r=>[r,cpu.regBases[r].reduce((x,base,i)=>x+bits[base]*2**i,0)]));
 const pc=cpu.entries.indexOf(cursor);
 return {pc:pc>=0?pc:null,halt:cursor===HALT,fault:cursor===FAULT,...values};
}
export function instruction(cpu,bits,cursor,{trace=false,limit=2000000}={}){
 const events=[];let visits=0,S=0,L=0;
 do {
  if(cursor<0)throw Error('Not runnable');
  if(++visits>limit)throw Error('Missing checkpoint');
  const e=crossSL(cpu.wire,bits,cursor);cursor=e.next;
  if(trace)events.push(e);e.entrance==='S'?S++:L++;
 }while(cursor>=0&&!cpu.entries.includes(cursor));
 return {cursor,visits,S,L,events};
}
export const FIBONACCI=Object.freeze([
 romWord('LDIA',0),romWord('LDIB',1),romWord('LDID',10),
 romWord('MOVCB'),romWord('ADD'),romWord('MOVAC'),romWord('DECD'),romWord('JNZD',3),romWord('HALT')
]);

/** Minimal actual assembler: labels resolve to retained ROM fields.
 * It never changes circuitry; each new image is loaded into the same
 * immutable physical ROM-bit locations. */
export function assembleMarbly8(source,slots=16){
 const labels=new Map(),records=[];
 for(const original of source.split(/\r?\n/)){
  let line=original.split(';',1)[0].trim();if(!line)continue;
  const label=line.match(/^([A-Za-z_][A-Za-z_0-9]*):/);
  if(label){
   if(labels.has(label[1]))throw Error('Duplicate label '+label[1]);
   labels.set(label[1],records.length);line=line.slice(label[0].length).trim();
  }
  if(line)records.push(line.split(/\s+/));
 }
 if(records.length>slots)throw Error('Program capacity');
 return records.map(([op,...args])=>{
  const hasArg=['JMP','JNZD','LDIA','LDIB','LDID','LOAD','STORE'].includes(op);
  if(args.length!==Number(hasArg))throw Error('Operand arity '+op);
  if(!hasArg)return romWord(op);
  const arg=/^\d+$/.test(args[0])?Number(args[0]):(['JMP','JNZD'].includes(op)?labels.get(args[0]):undefined);
  if(!Number.isInteger(arg))throw Error('Invalid operand '+args[0]);
  if(['JMP','JNZD'].includes(op)&&arg>=slots)throw Error('Branch out of ROM');
  if(['LOAD','STORE'].includes(op)&&arg>=16)throw Error('RAM address out of range');
  return romWord(op,arg);
 });
}
