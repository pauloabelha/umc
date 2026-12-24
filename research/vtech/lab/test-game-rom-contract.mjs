import assert from 'node:assert/strict';
import {createHash} from 'node:crypto';
import {makeCPU, loadCPUImage,BitCPU,HALT} from './bit-cpu.mjs';
import {compileMarbleGame} from './marblec-game.mjs';
import {assemble,encodeProgram} from './assemblyc.mjs';
const cpu=makeCPU({dataBits:32,slots:128,strategy:'shared-alu'}),compiled=compileMarbleGame(cpu);
// Read exactly the emitted runtime ROM bits, independently decode fields.
const image=encodeProgram(cpu,assemble(cpu,compiled.assembly)),widths=[2,5,7,7],word=21;
assert.equal(image.length,128*word);
const read=(pc)=>{let offset=pc*word;return widths.map(w=>{let n=0;for(let j=0;j<w;j++)n+=image[offset++]*2**j;return n;});};
const visited=new Set();
function replay(data){let pc=0;for(let count=1;count<=128;count++){
 visited.add(pc);const [op,adr,lo,hi]=read(pc);if(op===0)return {data:data>>>0,count};if(op===1){pc=lo;continue;}
 assert.ok(op===2||op===3);const b=(data>>>adr)&1;if(op===3)data=(data^(1<<adr))>>>0;pc=b?hi:lo;
 }throw Error('No HALT');}
const lines=[7,56,448,73,146,292,273,84],win=m=>lines.some(w=>(m&w)===w),mask=511;
function expected(x,o,turn,sq){const bit=1<<sq,base=x|(o<<9)|(turn<<18)|(sq<<19);if((x|o)&bit)return {data:(base|(1<<23))>>>0,kind:'occupied',next:null};
 const X=turn?x:x|bit,O=turn?o|bit:o;let flag=0,kind='continue',nextTurn=turn^1;
 if(win(X)){flag=1<<24;kind='X';nextTurn=turn;}else if(win(O)){flag=1<<25;kind='O';nextTurn=turn;}else if((X|O)===mask){flag=1<<26;kind='draw';nextTurn=turn;}
 return {data:(X|(O<<9)|(nextTurn<<18)|(sq<<19)|flag)>>>0,kind,next:[X,O,nextTurn]};}
const pending=[[0,0,0]],seen=new Set(['0,0,0']),terminal=new Set(),counts={occupied:0,continue:0,X:0,O:0,draw:0},maxima={},samples={};let checks=0,maxInstructions=0;
for(let k=0;k<pending.length;k++){
 const [x,o,t]=pending[k];for(let sq=0;sq<9;sq++){
  const ref=expected(x,o,t,sq);counts[ref.kind]++;
  for(const invalid of [0,1]){const data=(x|(o<<9)|(t<<18)|(sq<<19)|(invalid<<23))>>>0,res=replay(data);assert.equal(res.data,ref.data);checks++;maxInstructions=Math.max(maxInstructions,res.count);if(!maxima[ref.kind]||res.count>maxima[ref.kind]){maxima[ref.kind]=res.count;samples[ref.kind]={data,expected:ref.data};}}
  if(ref.next){const key=ref.next.join(',');if(ref.kind==='continue'){if(!seen.has(key)){seen.add(key);pending.push(ref.next);}}else terminal.add(key);}
 }
}
// Independent ISA replay is intentionally not the primitive implementation.
// Spot-check the longest ISA example in each class through actual S/L steps.
const primitive={};for(const [kind,s] of Object.entries(samples)){const m=new BitCPU(cpu,loadCPUImage(cpu,image,s.data));while(m.cursor!==HALT)m.instruction();assert.equal(m.observe().data,s.expected);primitive[kind]=m.crossings;}
assert.equal(pending.length,4520);assert.equal(checks,81360);assert.equal(visited.size,128);assert.equal(maxInstructions,45);
assert.deepEqual(counts,{occupied:24513,continue:13305,X:1834,O:948,draw:80});
assert.equal(terminal.size,958);
for(let sq=9;sq<16;sq++){const r=replay((sq<<19)>>>0);assert.equal(r.data&511,256);assert.equal((r.data>>>19)&15,sq);} // raw codes must be rejected by host selector
console.log(JSON.stringify({scope:'exhaustive emitted ROM on reachable nonterminal boards, inputs 0–8 and previous occupied flag 0/1; five actual primitive samples only',boards:pending.length,terminalBoards:terminal.size,checks,counts,visitedInstructions:visited.size,maxInstructions,primitiveSampleCrossings:primitive,romSha256:createHash('sha256').update(image).digest('hex'),rawOutOfDomainCodes:'9–15 alias square 8; explicit host selector guard required'},null,2));
