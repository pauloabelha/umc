// A fixed, bit-programmed machine using the same S/L primitive as the game.
// Four data bits and eight instruction words by default. ROM is retained
// switch state; neither program nor arithmetic is consulted by step().
import {Builder,crossSL} from './sl-network.mjs';
export const HALT=-2;
export const OP=Object.freeze({HALT:0,JMP:1,TEST:2,TGL:3});
const pow2=n=>Number.isInteger(n)&&n>=2&&(n&(n-1))===0;
export const bitName=(pc,field,b)=>'P'+pc+'.'+field+'.'+b;
export function makeCPU({dataBits=4,slots=8,strategy=slots>=32?'shared-decode':'shared-alu'}={}){
 if(!pow2(dataBits)||!pow2(slots)||dataBits>32||slots>128)throw Error('Power-of-two dimensions required');
 const aw=Math.log2(dataBits),pw=Math.log2(slots),ir=[],calls=new Map(),writes=new Map(),head=Array.from({length:slots},()=>ir.push(null)-1);
 const read=(bit,zero,one)=>{const id=ir.length;ir.push({bit,zero,one});if(!calls.has(bit))calls.set(bit,[]);calls.get(bit).push(id);return id;};
 const toggleCall=(bit,zero,one)=>{const id=ir.length;ir.push({bit,zero,one,toggle:true});if(!calls.has(bit))calls.set(bit,[]);calls.get(bit).push(id);return id;};
 const flip=(bit,next)=>{const id=ir.length;ir.push({bit,next});if(!writes.has(bit))writes.set(bit,[]);writes.get(bit).push(id);return id;};
 // Build a static binary decoder for the specified field. Leaves depend only
 // on the architectural index, not on any loaded program bit.
 function decode(pc,field,width,leaf,b=0,j=0){
  if(b===width)return leaf(j);
  return read(bitName(pc,field,b),decode(pc,field,width,leaf,b+1,j),decode(pc,field,width,leaf,b+1,j+(1<<b)));
 }
 const packed=strategy==='shared-decode',shared=packed||strategy==='shared-alu',mutable=bit=>/^[DAJ]\d+$/.test(bit),sharedReturn=shared?[ir.push({return:0})-1,ir.push({return:1})-1]:null;
 const globalTest=shared?Array.from({length:dataBits},(_,i)=>read('D'+i,...sharedReturn)):null;
 const globalToggle=shared?Array.from({length:dataBits},(_,i)=>toggleCall('D'+i,...sharedReturn)):null;
 // Transfer bits to shared, initially-zero address scratch; the common
 // decoder consumes and clears that scratch on its real local routes.
 function consume(prefix,width,leaf,b=0,j=0){
  if(b===width)return leaf(j);
  const z=consume(prefix,width,leaf,b+1,j),o=consume(prefix,width,leaf,b+1,j+(1<<b));
  return toggleCall(prefix+b,toggleCall(prefix+b,z,z),o);
 }
 function transfer(pc,field,width,target,prefix){
  let next=target;for(let b=width-1;b>=0;b--)next=read(bitName(pc,field,b),next,toggleCall(prefix+b,next,next));return next;
 }
 const commonJump=packed?consume('J',pw,i=>head[i]):null;
 const commonTest=packed?consume('A',aw,i=>globalTest[i]):null;
 const commonToggle=packed?consume('A',aw,i=>globalToggle[i]):null;
 const targets=[],marks=[];
 for(let pc=0;pc<slots;pc++){
  const target0=packed?transfer(pc,'lo',pw,commonJump,'J'):decode(pc,'lo',pw,i=>head[i]),target1=packed?transfer(pc,'hi',pw,commonJump,'J'):decode(pc,'hi',pw,i=>head[i]);
  const test=packed?transfer(pc,'addr',aw,commonTest,'A'):decode(pc,'addr',aw,i=>shared?globalTest[i]:read('D'+i,target0,target1));
  const toggle=packed?transfer(pc,'addr',aw,commonToggle,'A'):decode(pc,'addr',aw,i=>shared?globalToggle[i]:strategy==='caller-return'?toggleCall('D'+i,target0,target1):read('D'+i,flip('D'+i,target0),flip('D'+i,target1)));
  // Copy the generated root into a reserved stable PC node, with entry alias
  // rather than an artificial transition.
  if(shared){
   const data=read(bitName(pc,'op',0),test,toggle),jump=read(bitName(pc,'op',0),HALT,target0);
   const marker=ir.push({mark:pc,next:data})-1;marks.push(marker);targets.push([target0,target1]);
   ir[head[pc]]={alias:read(bitName(pc,'op',1),jump,marker)};
  }else ir[head[pc]]={alias:decode(pc,'op',2,i=>[HALT,target0,test,toggle][i])};
 }
 const g=new Builder(),entry=[],copies={};
 for(const [bit,ids] of calls){
  if(strategy!=='replicated'&&mutable(bit))continue;
  const w=writes.get(bit)??[];
  copies[bit]=ids.map((id,index)=>{const r=g.reader(bit+'.r'+index,w.length);entry[id]=r.read.input;return {...r,id};});
  for(const [j,id] of w.entries())entry[id]=copies[bit][0].writes[j].input;
 }
 // Caller-return bank: save the caller in both one-hot banks, then
 // destructively read one shared bit. The old bit selects the bank.
 // Scanning restores false marks; the true mark identifies its continuation,
 // clears its twin and optionally restores the shared bit.
 const bankRecords=[];
 if(strategy!=='replicated')for(const [bit,ids] of calls){
  if(!mutable(bit))continue;
  const [main,blind]=g.pair(bit+'.storage',0);
  const testIds=ids.filter(id=>!ir[id].toggle);
  let restore=[blind];if(testIds.length===0)g.link(blind,-3);
  while(restore.length<2*testIds.length)restore.push(...g.duplicate(bit+'.restore',restore.shift()));
  // Each memory bit has at least one TEST input in this architecture.
  const returnFor=new Map(testIds.map((id,j)=>[id,[restore[2*j],restore[2*j+1]]]));
  const bank=[0,1].map(v=>ids.map((id,j)=>{const [scan,base]=g.pair(bit+'.caller'+j+'.bank'+v,0);let b=[base];while(b.length<3)b.push(...g.duplicate(bit+'.marker',b.shift()));return {scan,set:b[0],restore:b[1],clear:b[2]};}));
  for(let j=0;j<ids.length;j++){entry[ids[j]]=bank[0][j].set.input;g.link(bank[0][j].set,bank[1][j].set.input);g.link(bank[1][j].set,main.input);}
  for(const v of [0,1]){
   g.connect(main.outputs[v],bank[v][0].scan.input);
   for(let j=0;j<ids.length;j++){
    const m=bank[v][j];g.connect(m.scan.outputs[0],m.restore.input);g.link(m.restore,j+1<ids.length?bank[v][j+1].scan.input:-3);
    g.connect(m.scan.outputs[1],bank[1-v][j].clear.input);
   }
  }
  bankRecords.push({bit,ids,bank,returnFor});
  copies[bit]=[{bitSite:main.outputs[0][0],shared:true}];
 }
 let pcBank=null;
 if(shared){
  pcBank=[0,1].map(v=>marks.map((_,j)=>{const [scan,base]=g.pair('PC'+j+'.bank'+v,0);let b=[base];while(b.length<3)b.push(...g.duplicate('PC'+j+'.return',b.shift()));return {scan,set:b[0],restore:b[1],clear:b[2]};}));
  for(let j=0;j<marks.length;j++)entry[marks[j]]=pcBank[0][j].set.input;
  for(const v of [0,1])entry[sharedReturn[v]]=pcBank[v][0].scan.input;
 }
 const dest=d=>d<0?d:ir[d].alias!==undefined?dest(ir[d].alias):entry[d];
 if(shared){
  for(let j=0;j<marks.length;j++){g.link(pcBank[0][j].set,pcBank[1][j].set.input);g.link(pcBank[1][j].set,dest(ir[marks[j]].next));}
  for(const v of [0,1])for(let j=0;j<marks.length;j++){const m=pcBank[v][j];g.connect(m.scan.outputs[0],m.restore.input);g.link(m.restore,j+1<marks.length?pcBank[v][j+1].scan.input:-3);g.connect(m.scan.outputs[1],pcBank[1-v][j].clear.input);g.link(pcBank[1-v][j].clear,dest(targets[j][v]));}
 }
 for(const {ids,bank,returnFor} of bankRecords)for(const v of [0,1])for(let j=0;j<ids.length;j++){const id=ids[j],n=ir[id],next=dest(v?n.one:n.zero),r=returnFor.get(id);if(r){g.link(bank[1-v][j].clear,r[v].input);g.link(r[v],next);}else g.link(bank[1-v][j].clear,next);}
 for(const [bit,rs] of Object.entries(copies)){
  if(rs[0].shared)continue;
  for(let i=0;i<rs.length;i++){const r=rs[i],n=ir[r.id];
   for(const v of [0,1]){g.connect(r.read.outputs[v],r.restore[v].input);g.link(r.restore[v],dest(v?n.one:n.zero));}
   const ws=writes.get(bit)??[];
   for(const [j,id] of ws.entries())g.link(r.writes[j],i+1<rs.length?rs[i+1].writes[j].input:dest(ir[id].next));
  }
 }
 if(g.wires.some(row=>row.some(v=>!Number.isInteger(v)||v===-1)))throw Error('Unwired output');
 return Object.freeze({dataBits,slots,aw,pw,initial:Uint8Array.from(g.bits),wire:Int32Array.from(g.wires.flat()),names:Object.freeze(g.names),entries:Object.freeze(head.map(dest)),copies:Object.freeze(Object.fromEntries(Object.entries(copies).map(([bit,rs])=>[bit,Object.freeze(rs.map(r=>r.bitSite))])))});
}
export function assemble(cpu,source){
 const labels=new Map(),lines=[];
 for(const raw of source.split('\n')){
  let s=raw.replace(/;.*/,'').trim();if(!s)continue;
  const label=s.match(/^([A-Za-z_]\w*):\s*(.*)$/);if(label){if(labels.has(label[1]))throw Error('Duplicate label');labels.set(label[1],lines.length);s=label[2];}
  if(s)lines.push(s.split(/[\s,]+/));
 }
 if(lines.length>cpu.slots)throw Error('Program exceeds ROM');
 const val=(x,max)=>{const n=labels.has(x)?labels.get(x):/^\d+$/.test(x??'')?Number(x):NaN;if(!Number.isInteger(n)||n<0||n>=max)throw Error('Invalid operand '+x);return n;};
 const program=lines.map(([mn,...args])=>{if(!Object.hasOwn(OP,mn))throw Error('Unknown opcode '+mn);if(mn==='HALT'){if(args.length)throw Error('HALT takes no operands');return {op:OP.HALT,addr:0,lo:0,hi:0};}if(mn==='JMP'){if(args.length!==1)throw Error('JMP takes one operand');return {op:OP.JMP,addr:0,lo:val(args[0],cpu.slots),hi:0};}if(args.length!==3)throw Error(mn+' takes bit, zero destination, one destination');return {op:OP[mn],addr:val(args[0],cpu.dataBits),lo:val(args[1],cpu.slots),hi:val(args[2],cpu.slots)};});
 while(program.length<cpu.slots)program.push({op:0,addr:0,lo:0,hi:0});return program;
}
export function loadCPU(cpu,program,data=0){
 if(program.length!==cpu.slots||!Number.isSafeInteger(data)||data<0||data>=2**cpu.dataBits)throw Error('Image out of range');
 const bits=cpu.initial.slice(),set=(name,v)=>{for(const i of cpu.copies[name]){bits[i]=v;bits[i+1]=v;}};
 for(let i=0;i<cpu.dataBits;i++)set('D'+i,Math.floor(data/2**i)%2);
 for(const [pc,w] of program.entries())for(const [field,width] of [['op',2],['addr',cpu.aw],['lo',cpu.pw],['hi',cpu.pw]]){
  if(!Number.isInteger(w[field])||w[field]<0||w[field]>=2**width)throw Error('Word out of range');
  for(let b=0;b<width;b++)set(bitName(pc,field,b),(w[field]>>b)&1);
 }
 return bits;
}
export class BitCPU {
 constructor(cpu,bits){this.cpu=cpu;this.bits=bits.slice();this.cursor=cpu.entries[0];this.crossings=0;this.pcByEntry=new Map(cpu.entries.map((v,i)=>[v,i]));}
 // The only operational rule: flip the shared bit, follow the observed outlet.
 step(){if(this.cursor<0)return null;const event=crossSL(this.cpu.wire,this.bits,this.cursor);this.cursor=event.next;this.crossings++;return event;}
 observe(){const pc=this.pcByEntry.get(this.cursor);if(pc===undefined&&this.cursor!==HALT)throw Error('Not at an instruction boundary');return {pc:pc??null,halt:this.cursor===HALT,data:Array.from({length:this.cpu.dataBits},(_,i)=>this.bits[this.cpu.copies['D'+i][0]]).reduce((v,b,i)=>v+b*2**i,0)};}
 instruction(limit=1e6){let visits=0;do{if(!this.step())break;if(++visits>limit)throw Error('No instruction boundary');}while(this.cursor>=0&&!this.pcByEntry.has(this.cursor));return this.observe();}
}
export const PROGRAMS=Object.freeze({
 increment:'TGL 0, done, carry1\ncarry1: TGL 1, done, carry2\ncarry2: TGL 2, done, carry3\ncarry3: TGL 3, done, done\ndone: HALT',
 decrement:'TGL 0, borrow1, done\nborrow1: TGL 1, borrow2, done\nborrow2: TGL 2, borrow3, done\nborrow3: TGL 3, done, done\ndone: HALT',
 zero:'loop: TEST 0, next, clear\nclear: TGL 0, next, next\nnext: HALT',
 jump:'JMP done\nTGL 0, done, done\ndone: HALT'
});
