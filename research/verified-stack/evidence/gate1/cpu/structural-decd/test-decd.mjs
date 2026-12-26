import assert from 'node:assert/strict';
import fs from 'node:fs';
const [dir,graphArg]=process.argv.slice(2); if(!graphArg)throw Error('Usage: LAB_DIR CIRCUIT_JSON');
const {makeMarbly8,loadProgram,instruction,romWord}=await import(dir+'/marbly8.mjs');
const {appendMarbly8RAM}=await import(dir+'/append-ram.mjs');
const reg=JSON.parse(fs.readFileSync(dir+'/register-cell.json','utf8'));
const paths=JSON.parse(fs.readFileSync(new URL('./decd-paths.json',import.meta.url),'utf8'));
const literal=JSON.parse(fs.readFileSync(graphArg,'utf8'));
const cpu=makeMarbly8(reg,{appendRAM:appendMarbly8RAM});
assert.deepEqual(Array.from(cpu.wire),literal.wire);
assert.deepEqual(cpu.entries,literal.entries);
let cases=0,steps=0;
for(let pc=0;pc<16;pc++){
 const program=Array.from({length:16},(_,i)=>romWord(i===pc?'DECD':'HALT',(i*17)%256));
 for(let d=0;d<256;d++){
  const regs={A:(d*19+pc)%256,B:(d*29+pc)%256,C:(d*31+pc)%256,D:d};
  const bits=loadProgram(cpu,program,regs),expected=loadProgram(cpu,program,{...regs,D:(d+255)%256});
  // Nonconstant RAM content and address for frame integrity; not used to drive outcome.
  for(let k=0;k<16;k++)cpu.ram.memoryBitSites[k].forEach((base,i)=> {
    const v=((d*3+11*k+pc)>>i)&1; const st=v?reg.ready1:reg.ready0;
    bits.set(st,base);expected.set(st,base);
  });
  let half=16;
  for(let i=0;i<8;i++){
    const stage=paths[pc].stages[i],b=!!(d&(1<<i));
    half+=18+6*(stage.r.count-1-stage.readId);
    const w=b?stage.w0:stage.w1, call=b?stage.write0Id:stage.write1Id;
    half+=13+4*(w.count-1-call); // 3 arm + 9 changed-write + 1 hit, plus skips.
    if(b)break;
  }
  const result=instruction(cpu,bits,cpu.entries[pc]);
  assert.equal(result.S,half);assert.equal(result.L,half);
  assert.equal(result.visits,2*half);assert.equal(result.cursor,pc===15?-3:cpu.entries[pc+1]);
  assert.deepEqual(bits,expected);
  cases++;steps+=result.visits;
 }
}
console.log('PASS',cases,'operand/PC cases on exact frozen graph; all full retained images, first PC/fault endpoints and meter exact; crossings:',steps);
