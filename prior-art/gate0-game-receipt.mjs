// Export literal first ISA receipt from the existing game CPU. No host
// instruction-level transition is accepted as a leaf event.
import assert from 'node:assert/strict';
import {pathToFileURL} from 'node:url';
import {join,resolve} from 'node:path';
import {writeFileSync} from 'node:fs';
import {createHash} from 'node:crypto';
const lab=resolve(process.argv[2]), target=resolve(process.argv[3]);
const {makeCPU,BitCPU,HALT,loadCPUImage}=await import(pathToFileURL(join(lab,'bit-cpu.mjs')));
const {compileMarbleGame}=await import(pathToFileURL(join(lab,'marblec-game.mjs')));
const {assemble,encodeProgram}=await import(pathToFileURL(join(lab,'assemblyc.mjs')));
const {INPUT}=await import(pathToFileURL(join(lab,'cpu-tic-tac-toe.mjs')));
const c=makeCPU({dataBits:32,slots:128,strategy:'shared-alu'}), g=compileMarbleGame(c);
const image=encodeProgram(c,assemble(c,g.assembly));
const m=new BitCPU(c,loadCPUImage(c,image,0));
const square=Number(process.argv[4]??0);
assert.ok(Number.isInteger(square)&&square>=0&&square<=8);
for(const [j,bit] of INPUT.entries()){
  const i=c.copies['D'+bit][0],v=(square>>j)&1;m.bits[i]=v;m.bits[i+1]=v;
}
assert.equal(c.entries.length,128);
assert.equal(new Set(c.entries).size,128);
const start=m.cursor, initial=Array.from(m.bits), events=[];
do {
 const e=m.step();
 assert.ok(e);
 events.push({site:e.site,inlet:e.entrance==='L'?1:0,old:e.old,outlet:e.out,new:e.bit,next:e.next});
 assert.ok(events.length<1000000);
} while (m.cursor!==HALT&&!m.pcByEntry.has(m.cursor));
const receipt={start,initial,events,finish:m.cursor,expected:Array.from(m.bits)};
assert.equal(events.length,168);
writeFileSync(target,JSON.stringify(receipt)+'\n');
console.log(JSON.stringify({square,events:events.length,start,finish:m.cursor,observation:m.observe(),entriesSha256:createHash('sha256').update(Buffer.from(Int32Array.from(c.entries).buffer)).digest('hex'),romSha256:createHash('sha256').update(image).digest('hex')}));
