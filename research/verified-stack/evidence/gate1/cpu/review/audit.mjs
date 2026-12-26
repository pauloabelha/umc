import assert from 'node:assert/strict';
import fs from 'node:fs';
import {join,resolve} from 'node:path';
import {pathToFileURL} from 'node:url';
const lab=resolve(process.argv[2]), out=resolve(process.argv[3]);
fs.mkdirSync(out,{recursive:true});
const {makeMarbly8,loadProgram,inspect,instruction,romWord,OPCODES}=await import(pathToFileURL(join(lab,'marbly8.mjs')));
const {appendMarbly8RAM}=await import(pathToFileURL(join(lab,'append-ram.mjs')));
const {buildFlagWord}=await import(pathToFileURL(join(lab,'register-flag-word.mjs')));
const reg=JSON.parse(fs.readFileSync(join(lab,'register-cell.json'),'utf8'));
const cpu=makeMarbly8(reg,{appendRAM:appendMarbly8RAM}),aw=buildFlagWord(8,reg);
let internal=0,boundaries=0;
for(let j=0;j<aw.wire.length;j++){
 if(aw.wire[j]>=0){assert.equal(cpu.wire[j],aw.wire[j]);internal++;}
 else boundaries++;
}
for(let i=0;i<8;i++){assert.equal(cpu.regBases.A[i],364*(7-i));assert.equal(cpu.regBases.B[i],364*(7-i)+16);}
console.log('literal entire ALU internal wire equality',internal,'internal links,',boundaries,'boundary links remapped');
const bit=(v,i)=>(v>>>i)&1;
function canonical(base,s){
 const b=base.slice();
 for(const r of ['A','B','C','D'])cpu.regBases[r].forEach((p,i)=>b.set(bit(s[r],i)?reg.ready1:reg.ready0,p));
 cpu.ram.memoryBitSites.forEach((word,a)=>word.forEach((p,i)=>b.set(bit(s.mem[a],i)?reg.ready1:reg.ready0,p)));
 cpu.ram.addressBitSites.forEach((p,i)=>b.set(bit(s.addr,3-Math.floor(Math.log2(i%15+1)))?reg.ready1:reg.ready0,p));
 return b;
}
function reference(w,s,slots){
 const t={...s,mem:s.mem.slice(),pc:s.pc+1,halt:false,fault:false};
 switch(w.op){
 case 0:t.pc=null;t.halt=true;break;
 case 1:t.pc=w.arg&(slots-1);break;
 case 2:t.C=s.B;break;
 case 3:t.B=(s.A+s.B)&255;break;
 case 4:t.A=s.C;break;
 case 5:t.D=(s.D+255)&255;break;
 case 6:if(s.D)t.pc=w.arg&(slots-1);break;
 case 7:t.D=w.arg;break;
 case 8:t.B=w.arg;break;
 case 9:t.A=w.arg;break;
 case 10:t.addr=w.arg&15;t.B=t.mem[t.addr];break;
 case 11:t.addr=w.arg&15;t.mem[t.addr]=s.B;break;
 case 12:t.B=s.C;break;
 case 13:t.C=s.A;break;
 case 14:t.B=(s.B-s.A)&255;break;
 case 15:t.D=s.B;break;
 default:throw Error('invalid opcode');
 }
 if(t.pc===slots){t.pc=null;t.fault=true;}
 return t;
}
let count=0,visits=0,overflow=0,branchTaken=0;
for(const pc of [0,15])for(let op=0;op<16;op++)for(let arg=0;arg<256;arg++)for(const D of op===6?[0,128]:[1]){
 const pg=Array.from({length:16},()=>romWord('HALT'));pg[pc]=romWord(op,arg);
 const base=loadProgram(cpu,pg),s={pc,A:(arg*79+pc)&255,B:(arg*117+op)&255,C:(arg*39+1)&255,D,mem:Array.from({length:16},(_,i)=>(arg+i*13+5)&255),addr:(arg+7)&15};
 const orig=canonical(base,s),b=orig.slice(),t=reference(pg[pc],s,16),got=instruction(cpu,b,cpu.entries[pc]);
 const obs=inspect(cpu,b,got.cursor);
 for(const k of ['pc','A','B','C','D','halt','fault'])assert.equal(obs[k],t[k],JSON.stringify({pc,op,arg,D,k}));
 assert.equal(Buffer.compare(b,canonical(base,t)),0);
 assert.equal(got.S,got.L);
 count++;visits+=got.visits;overflow+=t.fault?1:0;branchTaken+=op===6&&D?1:0;
}
console.log({count,visits,overflow,branchTaken});
// All 256 branch arguments and high-only nonzero D values check low-address decoding.
for(const D of [0,1,2,4,8,16,32,64,128,255]){
 const pg=[romWord('JNZD',0xf9)],b=loadProgram(cpu,pg,{A:0,B:0,C:0,D});
 const got=instruction(cpu,b,cpu.entries[0]),obs=inspect(cpu,b,got.cursor);
 assert.equal(obs.pc,D===0?1:9);assert.equal(obs.D,D);
}
console.log('all single set bits branch nonzero, high arg bits ignored');
// Check literal fallthrough at final PC is fault, not halt.
const pg=Array.from({length:16},()=>romWord('HALT'));pg[15]=romWord('LDIB',173);
const initial=loadProgram(cpu,pg),bits=initial.slice(),rec=instruction(cpu,bits,cpu.entries[15],{trace:true});
assert.equal(rec.cursor,-3);assert.equal(inspect(cpu,bits,rec.cursor).B,173);
const json={start:cpu.entries[15],initial:Array.from(initial),events:rec.events.map(e=>({site:e.site,inlet:e.entrance==='L'?1:0,old:e.old,outlet:e.out,new:e.bit,next:e.next})),finish:rec.cursor,expected:Array.from(bits)};
fs.writeFileSync(join(out,'overflow.json'),JSON.stringify(json));
// Existing builder accepts malformed bytes: report separately; no requirement weakening.
for(const [name,fn] of [
 ['NaN opcode',()=>romWord(NaN,0)],['fractional opcode',()=>romWord(2.5,1)],['NaN argument',()=>romWord('LDIA',NaN)],
 ['fractional argument',()=>romWord('LDIA',1.75)],['raw invalid opcode',()=>loadProgram(cpu,[{op:16,arg:0}])],
 ['negative register',()=>loadProgram(cpu,[],{A:-1,B:0,C:0,D:0})],
 ['undefined opcode',()=>romWord(undefined,0)]]) {
 try {fn();console.log('ACCEPTED malformed',name);}catch(e){console.log('REJECTED malformed',name,e.message);}
}
console.log('PASS independent exhaustive argument/last-slot/whole-ready-image checks');
