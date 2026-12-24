import assert from 'node:assert/strict';
import {makeCPU,loadCPU,BitCPU} from './bit-cpu.mjs';
import {compileMarbleC,EXAMPLES} from './marblec.mjs';
const cpu=makeCPU({slots:16}),rows=[];
for(const [name,source] of Object.entries(EXAMPLES)){
 const c=compileMarbleC(source,{dataBits:cpu.dataBits,slots:cpu.slots});console.log(name,c.words,c.assembly);
 for(let d=0;d<16;d++){const m=new BitCPU(cpu,loadCPU(cpu,c.program,d));let n=0,s=m.observe();while(!s.halt&&n++<200)s=m.instruction();assert.ok(s.halt);assert.equal(s.data,name==='increment'?(d+1)%16:name==='countdown'?0:((d&1)&&!(d&2)?d+2:d));assert.deepEqual(m.bits,loadCPU(cpu,c.program,s.data));rows.push({name,d,result:s.data,crossings:m.crossings,words:c.words});}
}
// Exhaustive small-word assignment, comparisons and branch selection.
for(let k=0;k<16;k++)for(const [src,ref] of [
 ['u4 x; x = '+k+'; halt();',x=>k],
 ['u4 x; if (x == '+k+') { x++; } else { x--; } halt();',x=>(x+(x===k?1:15))%16],
 ['u4 x; if (x != '+k+') { x = '+k+'; } halt();',x=>k],
]){
 const c=compileMarbleC(src,cpu);
 for(let x=0;x<16;x++){const m=new BitCPU(cpu,loadCPU(cpu,c.program,x));let z=m.observe(),n=0;while(!z.halt&&n++<100)z=m.instruction();assert.ok(z.halt);assert.equal(z.data,ref(x));assert.deepEqual(m.bits,loadCPU(cpu,c.program,z.data));rows.push({name:'exhaustive word',d:x,result:z.data,crossings:m.crossings,words:c.words});}
}
for(const bad of ['u4 x; bit y; halt();','bit x; x = 2;','bit x; bit x;','x++;','bit x; if (x == 4) { x++; }','bit x; while (x) {'])assert.throws(()=>compileMarbleC(bad));
console.log(JSON.stringify({cases:rows.length,examples:rows.slice(0,48),maxCrossings:Math.max(...rows.map(x=>x.crossings))},null,2));
