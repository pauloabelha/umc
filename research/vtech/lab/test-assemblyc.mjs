import assert from 'node:assert/strict';
import {assemble,encodeProgram,decodeProgram,format} from './assemblyc.mjs';
import {makeCPU,loadCPU,loadCPUImage,BitCPU,PROGRAMS} from './bit-cpu.mjs';
let cases=0;for(const slots of [8,16]){const cpu=makeCPU({slots}),wire=cpu.wire.slice();
 for(const source of Object.values(PROGRAMS)){const program=assemble(cpu,source),rom=encodeProgram(cpu,program);assert.deepEqual(decodeProgram(cpu,rom),program);assert.equal(rom.length,slots*format(cpu).reduce((s,[,w])=>s+w,0));for(let d=0;d<16;d++){const image=loadCPUImage(cpu,rom,d);assert.deepEqual(image,loadCPU(cpu,program,d));const m=new BitCPU(cpu,image);let loops=0;while(m.cursor>=0&&loops++<40)m.instruction();assert.ok(m.cursor===-2);assert.deepEqual(cpu.wire,wire);cases++;}}
 assert.throws(()=>loadCPUImage(cpu,new Uint8Array(1),0));const bad=encodeProgram(cpu,assemble(cpu,'HALT'));bad[0]=2;assert.throws(()=>loadCPUImage(cpu,bad,0));}
console.log(JSON.stringify({cases,scope:'Marbly word/ROM roundtrip; direct ROM loader identical; fixed wire bytes unchanged; actual local execution; malformed ROM rejected'},null,2));
